import 'package:data/api/night_ko_api_client.dart';
import 'package:domain/alerts/alert_notification_service.dart';
import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/alerts/notification_access.dart';
import 'package:domain/events/fight_event.dart';
import 'package:domain/fights/fight.dart';
import 'package:domain/fights/fighter.dart';
import 'package:domain/organizations/organization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presentation/app/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

final testNow = DateTime.utc(2026, 12, 5, 17);

ProviderContainer testContainer({
  required SharedPreferences preferences,
  NightKoApi? api,
  FakeNotifications? notifications,
  Stream<String> Function()? pushTokens,
}) => ProviderContainer(
  overrides: [
    sharedPreferencesProvider.overrideWithValue(preferences),
    apiProvider.overrideWithValue(api ?? FakeApi()),
    deviceIdProvider.overrideWithValue('test-device'),
    alertNotificationServiceProvider.overrideWithValue(notifications ?? FakeNotifications()),
    clockProvider.overrideWithValue(() => testNow),
    pushTokensProvider.overrideWithValue(pushTokens ?? Stream.empty),
  ],
);

Fight testFight({int id = 13307, TimingState state = TimingState.scheduled, String segment = 'Main', int order = 1}) =>
    Fight(
      id: id,
      eventId: 1352,
      fightOrder: order,
      status: state == TimingState.finished ? 'Final' : 'Upcoming',
      cardSegment: segment,
      cardSegmentStartTime: DateTime.utc(2026, 12, 5, 18),
      cardSegmentBroadcaster: 'Paramount+',
      weightClass: 'Middleweight',
      possibleRounds: 5,
      fighters: const [
        Fighter(
          id: 1,
          name: 'Israel Adesanya',
          nickname: null,
          country: null,
          countryCode: null,
          record: FighterRecord(wins: 24, losses: 6, draws: 0, noContests: 0),
          corner: null,
          outcome: null,
        ),
        Fighter(
          id: 2,
          name: 'Roman Kopylov',
          nickname: null,
          country: null,
          countryCode: null,
          record: FighterRecord(wins: 16, losses: 5, draws: 0, noContests: 0),
          corner: null,
          outcome: null,
        ),
      ],
      resultMethod: state == TimingState.finished ? 'Decision (unanimous)' : null,
      endingRound: state == TimingState.finished ? 5 : null,
      endingTime: state == TimingState.finished ? '00:00' : null,
      fightOpenAt: state == TimingState.startingSoon ? DateTime.utc(2026, 12, 5, 18, 3) : null,
      startedAt: state == TimingState.live ? DateTime.utc(2026, 12, 5, 18, 5) : null,
      fightOverAt: null,
      completedAt: null,
      timingState: state,
    );

FightAlert testAlert({int id = 13307, int minutes = 15, TimingState state = TimingState.scheduled}) {
  final fight = testFight(id: id, state: state);
  return FightAlert(
    fight: fight,
    reminderMinutes: minutes,
    remindAt: fight.cardSegmentStartTime.subtract(Duration(minutes: minutes)),
  );
}

FightEvent testEvent({List<Fight>? fights, int id = 1352, String status = 'Upcoming'}) => FightEvent(
  id: id,
  organizationId: 1,
  name: 'UFC Fight Night: Adesanya vs Kopylov',
  startTime: DateTime.utc(2026, 12, 5, 18),
  timeZone: 'America/New_York',
  status: status,
  liveFightId: null,
  liveRoundNumber: null,
  liveRoundElapsedTime: null,
  city: 'Las Vegas',
  state: 'Nevada',
  country: 'United States',
  countryCode: 'US',
  venue: 'UFC Apex',
  syncedAt: DateTime.utc(2026, 12, 4, 12),
  fights: fights ?? [testFight()],
);

final class FakeNotifications implements AlertNotificationService {
  bool enabled = true;
  int permissionRequests = 0;
  final scheduled = <FightAlert>[];
  final shown = <FightAlert>[];
  final cancelled = <int>[];

  @override
  Future<bool> get isEnabled async => enabled;
  @override
  Future<NotificationAccess> access() async => NotificationAccess(enabled: enabled, exactAlarms: true);
  @override
  Future<NotificationAccess> requestPermissions() async {
    permissionRequests++;
    return access();
  }

  @override
  Future<void> refreshTimeZone() async {}
  @override
  Future<void> scheduleEarly(FightAlert alert) async => scheduled.add(alert);
  @override
  Future<void> showStartingSoon(FightAlert alert) async => shown.add(alert);
  @override
  Future<void> showUpNext(FightAlert alert) async => shown.add(alert);
  @override
  Future<void> cancelEarly(int fightId) async {}
  @override
  Future<void> cancelStartingSoon(int fightId) async {}
  @override
  Future<void> cancelAll(int fightId) async => cancelled.add(fightId);
}

final class FakeApi implements NightKoApi {
  List<Organization> organizations = const [Organization(slug: 'ufc', name: 'Ultimate Fighting Championship')];
  FightEvent? nextEvent = testEvent();
  int nextCalls = 0;
  bool failNext = false;
  final events = <int, FightEvent>{};
  final alerts = <int, FightAlert>{};
  final fights = <int, Fight>{13307: testFight()};
  bool failOrganizations = false;
  bool failAlerts = false;
  bool failNextPut = false;
  bool failNextDelete = false;
  int putCalls = 0;
  int deleteCalls = 0;

  @override
  Future<List<Organization>> getOrganizations() async {
    if (failOrganizations) throw const ApiException('Offline');
    return organizations;
  }

  @override
  Future<FightEvent> getNextEvent(String organizationSlug) async {
    nextCalls++;
    if (failNext) throw const ApiException('Offline');
    final event = nextEvent;
    if (event == null) throw const ApiException('No upcoming event', statusCode: 404);
    return event;
  }

  @override
  Future<FightEvent> getEvent(int eventId) async {
    final event = events[eventId] ?? nextEvent;
    if (event == null || event.id != eventId) throw const ApiException('Event not found', statusCode: 404);
    return event;
  }

  @override
  Future<List<FightAlert>> getAlerts(String deviceId) async {
    if (failAlerts) throw const ApiException('Offline');
    return alerts.values.toList();
  }

  @override
  Future<FightAlert> putAlert(String deviceId, int fightId, int reminderMinutes) async {
    putCalls++;
    if (failNextPut) {
      failNextPut = false;
      throw const ApiException('PUT failed');
    }
    final fight = fights[fightId] ?? testFight(id: fightId);
    final alert = FightAlert(
      fight: fight,
      reminderMinutes: reminderMinutes,
      remindAt: fight.cardSegmentStartTime.subtract(Duration(minutes: reminderMinutes)),
    );
    alerts[fightId] = alert;
    return alert;
  }

  @override
  Future<void> deleteAlert(String deviceId, int fightId) async {
    deleteCalls++;
    if (failNextDelete) {
      failNextDelete = false;
      throw const ApiException('DELETE failed');
    }
    if (!alerts.containsKey(fightId)) throw const ApiException('Alert not found', statusCode: 404);
    alerts.remove(fightId);
  }

  final pushTokens = <String>[];

  @override
  Future<bool> putPushToken(String deviceId, String token) async {
    pushTokens.add(token);
    return true;
  }
}
