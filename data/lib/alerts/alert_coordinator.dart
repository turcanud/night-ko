import 'package:domain/alerts/alert_notification_service.dart';
import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/core/json.dart';
import 'package:domain/fights/fight.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class AlertCoordinator {
  const AlertCoordinator(this._notifications, this._preferences, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AlertNotificationService _notifications;
  final SharedPreferences _preferences;
  final DateTime Function() _clock;

  /// [alerts] must be the device's full alert list: dedup keys of fights not in it are pruned.
  Future<void> reconcile(List<FightAlert> alerts, {bool reschedule = false}) async {
    // The Workmanager isolate writes dedup keys behind this instance's in-memory cache.
    // ponytail: no cross-isolate lock; a foreground and background reconcile in the same instant can still both notify.
    await _preferences.reload();
    final ids = {for (final alert in alerts) '${alert.fight.id}'};
    for (final key in _preferences.getKeys()) {
      final parts = key.split('.'); // night_ko.<scheduled|notified>.<kind>.<fightId>.<timestamp>
      if (parts.length > 3 && parts[0] == 'night_ko' && const {'scheduled', 'notified'}.contains(parts[1])) {
        if (!ids.contains(parts[3])) await _preferences.remove(key);
      }
    }
    for (final alert in alerts) {
      await _reconcile(alert, reschedule: reschedule);
    }
  }

  Future<void> _reconcile(FightAlert alert, {required bool reschedule}) async {
    final fight = alert.fight;
    switch (fight.timingState) {
      case TimingState.scheduled:
        await _scheduleEarly(alert, reschedule: reschedule);
      case TimingState.startingSoon:
        await _notifications.cancelEarly(fight.id);
        final openedAt = fight.fightOpenAt;
        if (openedAt == null) return;
        final key = _startingSoonKey(fight.id, openedAt);
        if (_preferences.getBool(key) ?? false) return;
        if (!await _notifications.isEnabled) return;
        await _notifications.showStartingSoon(alert);
        await _preferences.setBool(key, true);
      case TimingState.live:
        await _notifications.cancelEarly(fight.id);
        await _notifications.cancelStartingSoon(fight.id);
      case TimingState.finished:
      case TimingState.unknown:
        await _notifications.cancelAll(fight.id);
    }
  }

  Future<void> _scheduleEarly(FightAlert alert, {required bool reschedule}) async {
    final fightId = alert.fight.id;
    if (!alert.remindAt.isAfter(_clock().toUtc())) {
      await _notifications.cancelEarly(fightId);
      return;
    }
    final key = _earlyKey(alert);
    if (!reschedule && (_preferences.getBool(key) ?? false)) return;
    if (!await _notifications.isEnabled) return;
    if (reschedule) await _notifications.cancelEarly(fightId);
    await _notifications.scheduleEarly(alert);
    await _preferences.setBool(key, true);
  }

  Future<void> updateReminder(FightAlert alert) async {
    await _notifications.cancelEarly(alert.fight.id);
    await _reconcile(alert, reschedule: true);
  }

  Future<void> remove(int fightId) => _notifications.cancelAll(fightId);

  static String _earlyKey(FightAlert alert) =>
      'night_ko.scheduled.early.${alert.fight.id}.${Json.dateToJson(alert.remindAt)}';

  static String _startingSoonKey(int fightId, DateTime openedAt) =>
      'night_ko.notified.starting_soon.$fightId.${Json.dateToJson(openedAt)}';
}
