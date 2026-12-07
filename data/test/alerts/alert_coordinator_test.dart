import 'package:data/alerts/alert_coordinator.dart';
import 'package:data/notifications/local_alert_notification_service.dart';
import 'package:domain/alerts/alert_notification_service.dart';
import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/alerts/notification_access.dart';
import 'package:domain/fights/fight.dart';
import 'package:domain/fights/fighter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  late FakeNotifications notifications;
  late DateTime now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    notifications = FakeNotifications();
    now = DateTime.utc(2026, 12, 5, 17);
  });

  AlertCoordinator coordinator() => AlertCoordinator(notifications, preferences, clock: () => now);

  test('schedules a future early reminder once and skips a past reminder', () async {
    final alert = testAlert();
    await coordinator().reconcile([alert]);
    await coordinator().reconcile([alert]);

    expect(notifications.scheduled, hasLength(1));
    expect(notifications.scheduled.single.remindAt, DateTime.utc(2026, 12, 5, 17, 45));

    now = DateTime.utc(2026, 12, 5, 18);
    await coordinator().reconcile([alert]);
    expect(notifications.scheduled, hasLength(1));
    expect(notifications.cancelledEarly, contains(alert.fight.id));
  });

  test('reminder updates cancel the old schedule and deletion cancels all', () async {
    final original = testAlert();
    await coordinator().reconcile([original]);
    final updated = testAlert(minutes: 30);
    await coordinator().updateReminder(updated);

    expect(notifications.scheduled.last.remindAt, DateTime.utc(2026, 12, 5, 17, 30));
    expect(notifications.cancelledEarly.where((id) => id == original.fight.id), hasLength(2));

    await coordinator().remove(original.fight.id);
    expect(notifications.cancelledAll, contains(original.fight.id));
  });

  test('starting soon notifies exactly once across refreshes and coordinator recreation', () async {
    final alert = testAlert(state: TimingState.startingSoon, openedAt: DateTime.utc(2026, 12, 5, 18, 3));
    await coordinator().reconcile([alert]);
    await coordinator().reconcile([alert]);
    await coordinator().reconcile([alert]);

    expect(notifications.shown, hasLength(1));
    expect(preferences.getBool('night_ko.notified.starting_soon.13307.2026-12-05T18:03:00.000Z'), isTrue);
  });

  test('live, finished, and unknown states never show starting soon', () async {
    for (final state in [TimingState.live, TimingState.finished, TimingState.unknown]) {
      await coordinator().reconcile([testAlert(state: state, openedAt: DateTime.utc(2026, 12, 5, 18, 3))]);
    }
    expect(notifications.shown, isEmpty);
    expect(notifications.cancelledAll, hasLength(2));
  });

  test('denied permission does not consume the walkout deduplication key', () async {
    notifications.enabled = false;
    final alert = testAlert(state: TimingState.startingSoon, openedAt: DateTime.utc(2026, 12, 5, 18, 3));
    await coordinator().reconcile([alert]);
    notifications.enabled = true;
    await coordinator().reconcile([alert]);
    expect(notifications.shown, hasLength(1));
  });

  test('honours background-isolate dedup keys and prunes keys of removed alerts', () async {
    final alert = testAlert(state: TimingState.startingSoon, openedAt: DateTime.utc(2026, 12, 5, 18, 3));
    const key = 'night_ko.notified.starting_soon.13307.2026-12-05T18:03:00.000Z';
    // Another isolate wrote the key; `preferences` still holds its stale in-memory cache.
    SharedPreferences.setMockInitialValues({key: true, 'night_ko.device_id': 'kept'});
    await coordinator().reconcile([alert]);
    expect(notifications.shown, isEmpty);

    await coordinator().reconcile([]);
    expect(preferences.getKeys(), {'night_ko.device_id'});
  });

  test('notification IDs are stable positive 31-bit values', () {
    expect(earlyNotificationId(13307), earlyNotificationId(13307));
    expect(startingSoonNotificationId(13307), greaterThan(earlyNotificationId(13307)));
    expect(startingSoonNotificationId(13307), lessThan(1 << 31));
  });
}

final class FakeNotifications implements AlertNotificationService {
  bool enabled = true;
  final scheduled = <FightAlert>[];
  final shown = <FightAlert>[];
  final cancelledEarly = <int>[];
  final cancelledStarting = <int>[];
  final cancelledAll = <int>[];
  int permissionRequests = 0;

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
  Future<void> cancelEarly(int fightId) async => cancelledEarly.add(fightId);
  @override
  Future<void> cancelStartingSoon(int fightId) async => cancelledStarting.add(fightId);
  @override
  Future<void> cancelAll(int fightId) async => cancelledAll.add(fightId);
}

FightAlert testAlert({int minutes = 15, TimingState state = TimingState.scheduled, DateTime? openedAt}) {
  final segmentStart = DateTime.utc(2026, 12, 5, 18);
  final fight = Fight(
    id: 13307,
    eventId: 1352,
    fightOrder: 1,
    status: state == TimingState.finished ? 'Final' : 'Upcoming',
    cardSegment: 'Main',
    cardSegmentStartTime: segmentStart,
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
        record: null,
        corner: null,
        outcome: null,
      ),
      Fighter(
        id: 2,
        name: 'Roman Kopylov',
        nickname: null,
        country: null,
        countryCode: null,
        record: null,
        corner: null,
        outcome: null,
      ),
    ],
    resultMethod: null,
    endingRound: null,
    endingTime: null,
    fightOpenAt: openedAt,
    startedAt: null,
    fightOverAt: null,
    completedAt: null,
    timingState: state,
  );
  return FightAlert(
    fight: fight,
    reminderMinutes: minutes,
    remindAt: segmentStart.subtract(Duration(minutes: minutes)),
  );
}
