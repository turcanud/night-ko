import 'package:data/api/night_ko_api_client.dart';
import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/fights/fight.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_providers.dart';

final alertsControllerProvider = NotifierProvider<AlertsController, AlertsState>(AlertsController.new);

final class AlertsState {
  AlertsState({
    required List<FightAlert> alerts,
    required this.isLoading,
    required this.isStale,
    required this.error,
    required this.lastSuccessfulRefresh,
    required Set<int> mutatingFightIds,
  }) : alerts = List.unmodifiable(alerts),
       mutatingFightIds = Set.unmodifiable(mutatingFightIds);

  final List<FightAlert> alerts;
  final bool isLoading;
  final bool isStale;
  final String? error;
  final DateTime? lastSuccessfulRefresh;
  final Set<int> mutatingFightIds;

  AlertsState copyWith({
    List<FightAlert>? alerts,
    bool? isLoading,
    bool? isStale,
    String? error,
    DateTime? lastSuccessfulRefresh,
    Set<int>? mutatingFightIds,
  }) => AlertsState(
    alerts: alerts ?? this.alerts,
    isLoading: isLoading ?? this.isLoading,
    isStale: isStale ?? this.isStale,
    error: error,
    lastSuccessfulRefresh: lastSuccessfulRefresh ?? this.lastSuccessfulRefresh,
    mutatingFightIds: mutatingFightIds ?? this.mutatingFightIds,
  );
}

class AlertsController extends Notifier<AlertsState> {
  Future<void>? _activeRefresh;
  final _mutations = <int>{};

  @override
  AlertsState build() {
    try {
      final cached = ref.read(cacheProvider).readAlerts();
      return AlertsState(
        alerts: cached?.value ?? const [],
        isLoading: cached == null,
        isStale: cached != null,
        error: null,
        lastSuccessfulRefresh: cached?.savedAt,
        mutatingFightIds: const {},
      );
    } on FormatException {
      return AlertsState(
        alerts: const [],
        isLoading: true,
        isStale: false,
        error: 'Saved alerts could not be read. Refresh to replace them.',
        lastSuccessfulRefresh: null,
        mutatingFightIds: const {},
      );
    }
  }

  Future<void> refresh() {
    final active = _activeRefresh;
    if (active != null) return active;
    if (_mutations.isNotEmpty) return Future.value();
    final future = _refresh();
    _activeRefresh = future;
    return future.whenComplete(() => _activeRefresh = null);
  }

  Future<void> _refresh() async {
    state = state.copyWith(isLoading: state.alerts.isEmpty, error: null);
    try {
      final alerts = await ref.read(apiProvider).getAlerts(ref.read(deviceIdProvider));
      if (!ref.mounted) return;
      final now = ref.read(clockProvider)().toUtc();
      await ref.read(cacheProvider).writeAlerts(alerts, now);
      if (!ref.mounted) return;
      state = state.copyWith(alerts: alerts, isLoading: false, isStale: false, lastSuccessfulRefresh: now);
      await _reconcile(alerts);
    } on ApiException catch (error) {
      if (ref.mounted) {
        state = state.copyWith(isLoading: false, isStale: state.alerts.isNotEmpty, error: error.message);
      }
    }
  }

  Future<String?> saveAlert(Fight fight, {bool selected = true, int reminderMinutes = 15}) async {
    if (_mutations.contains(fight.id)) return null;
    if (selected && fight.timingState == TimingState.finished && !_contains(fight.id)) {
      return 'Finished fights cannot be selected.';
    }
    await _activeRefresh;
    if (!ref.mounted) return null;
    _mutations.add(fight.id);
    state = state.copyWith(mutatingFightIds: _mutations);
    var succeeded = false;
    String? result;
    try {
      if (selected) {
        final alert = await ref.read(apiProvider).putAlert(ref.read(deviceIdProvider), fight.id, reminderMinutes);
        if (!ref.mounted) return null;
        if (state.alerts.isEmpty) await ref.read(notificationStatusProvider.notifier).request();
        if (!ref.mounted) return null;
        await _commit(_upsert(alert));
        succeeded = true;
        await ref.read(alertCoordinatorProvider).updateReminder(alert);
      } else {
        try {
          await ref.read(apiProvider).deleteAlert(ref.read(deviceIdProvider), fight.id);
        } on ApiException catch (error) {
          if (error.statusCode != 404) rethrow;
        }
        if (!ref.mounted) return null;
        await _commit(state.alerts.where((alert) => alert.fight.id != fight.id).toList());
        succeeded = true;
        await ref.read(alertCoordinatorProvider).remove(fight.id);
      }
    } on ApiException catch (error) {
      result = error.message;
    } catch (_) {
      result = 'The alert was saved, but its device notification could not be updated.';
    } finally {
      _mutations.remove(fight.id);
      if (ref.mounted) state = state.copyWith(mutatingFightIds: _mutations);
    }
    if (succeeded && ref.mounted) await refresh();
    return result;
  }

  Future<String?> saveReminder(FightAlert alert, int reminderMinutes) =>
      saveAlert(alert.fight, selected: true, reminderMinutes: reminderMinutes);

  Future<void> _commit(List<FightAlert> alerts) async {
    final now = ref.read(clockProvider)().toUtc();
    state = state.copyWith(alerts: alerts, isStale: false, lastSuccessfulRefresh: now);
    await ref.read(cacheProvider).writeAlerts(alerts, now);
  }

  Future<void> _reconcile(List<FightAlert> alerts, {bool reschedule = false}) async {
    try {
      await ref.read(alertCoordinatorProvider).reconcile(alerts, reschedule: reschedule);
    } catch (_) {
      state = state.copyWith(error: 'Alerts loaded, but device notifications could not be updated.');
    }
  }

  Future<void> reconcileAfterTimeZoneChange() async {
    // reconcile() treats its list as complete and cancels whatever is missing; until alerts have loaded once
    // (from cache or server), it isn't.
    if (state.lastSuccessfulRefresh == null) return;
    await _reconcile(state.alerts, reschedule: true);
  }

  List<FightAlert> _upsert(FightAlert alert) {
    final existing = state.alerts.indexWhere((item) => item.fight.id == alert.fight.id);
    if (existing < 0) return [...state.alerts, alert];
    return [for (var index = 0; index < state.alerts.length; index++) index == existing ? alert : state.alerts[index]];
  }

  bool _contains(int fightId) => state.alerts.any((alert) => alert.fight.id == fightId);
}
