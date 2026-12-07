import 'package:data/api/night_ko_api_client.dart';
import 'package:domain/events/fight_event.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_providers.dart';
import '../../../../app/session_controller.dart';

final eventControllerProvider = NotifierProvider<EventController, EventState>(EventController.new);

final class EventState {
  const EventState({
    required this.event,
    required this.isLoading,
    required this.isRefreshing,
    required this.isStale,
    required this.isEmpty,
    required this.emptyMessage,
    required this.error,
    required this.lastSuccessfulRefresh,
  });

  final FightEvent? event;
  final bool isLoading;
  final bool isRefreshing;
  final bool isStale;
  final bool isEmpty;
  final String emptyMessage;
  final String? error;
  final DateTime? lastSuccessfulRefresh;

  EventState copyWith({
    FightEvent? event,
    bool clearEvent = false,
    bool? isLoading,
    bool? isRefreshing,
    bool? isStale,
    bool? isEmpty,
    String? emptyMessage,
    String? error,
    DateTime? lastSuccessfulRefresh,
  }) => EventState(
    event: clearEvent ? null : event ?? this.event,
    isLoading: isLoading ?? this.isLoading,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    isStale: isStale ?? this.isStale,
    isEmpty: isEmpty ?? this.isEmpty,
    emptyMessage: emptyMessage ?? this.emptyMessage,
    error: error,
    lastSuccessfulRefresh: lastSuccessfulRefresh ?? this.lastSuccessfulRefresh,
  );
}

class EventController extends Notifier<EventState> {
  Future<void>? _activeRefresh;

  @override
  EventState build() {
    try {
      final cached = ref.read(cacheProvider).readEvent();
      return EventState(
        event: cached?.value,
        isLoading: cached == null,
        isRefreshing: false,
        isStale: cached != null,
        isEmpty: false,
        emptyMessage: '',
        error: null,
        lastSuccessfulRefresh: cached?.savedAt,
      );
    } on FormatException {
      return const EventState(
        event: null,
        isLoading: true,
        isRefreshing: false,
        isStale: false,
        isEmpty: false,
        emptyMessage: '',
        error: 'Saved event data could not be read. Refresh to replace it.',
        lastSuccessfulRefresh: null,
      );
    }
  }

  Future<void> refresh({bool loadNext = false, int? eventId}) {
    final active = _activeRefresh;
    if (active != null) {
      if (eventId == null) return active;
      return active.whenComplete(() => refresh(eventId: eventId));
    }
    final future = _refresh(loadNext: loadNext, eventId: eventId);
    _activeRefresh = future;
    return future.whenComplete(() => _activeRefresh = null);
  }

  Future<void> _refresh({required bool loadNext, required int? eventId}) async {
    final organization = ref.read(sessionControllerProvider).selectedOrganization;
    if (organization == null && eventId == null) return;
    if (eventId != null && state.event?.id != eventId) {
      state = state.copyWith(clearEvent: true, isEmpty: false);
    }
    state = state.copyWith(isLoading: state.event == null, isRefreshing: state.event != null, error: null);
    try {
      final current = state.event;
      final event = eventId != null
          ? await ref.read(apiProvider).getEvent(eventId)
          : current != null && !loadNext
          ? await ref.read(apiProvider).getEvent(current.id)
          : await ref.read(apiProvider).getNextEvent(organization!);
      if (!ref.mounted) return;
      final now = ref.read(clockProvider)().toUtc();
      await ref.read(cacheProvider).writeEvent(event, now);
      if (!ref.mounted) return;
      state = state.copyWith(
        event: event,
        isLoading: false,
        isRefreshing: false,
        isStale: false,
        isEmpty: false,
        lastSuccessfulRefresh: now,
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      if (error.statusCode == 404 && (loadNext || eventId != null || state.event == null)) {
        await ref.read(cacheProvider).clearEvent();
        if (!ref.mounted) return;
        state = state.copyWith(
          clearEvent: true,
          isLoading: false,
          isRefreshing: false,
          isStale: false,
          isEmpty: true,
          emptyMessage: eventId == null ? 'No upcoming event' : 'Event $eventId unavailable',
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          isRefreshing: false,
          isStale: state.event != null,
          error: error.message,
        );
      }
    }
  }
}
