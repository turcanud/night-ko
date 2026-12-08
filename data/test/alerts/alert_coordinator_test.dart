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
    expect(notifications.cancelledAll, hasLength(1)); // finished only
  });

  test('unknown state keeps the scheduled early reminder and sends nothing new', () async {
    await coordinator().reconcile([testAlert()]);
    await coordinator().reconcile([testAlert(state: TimingState.unknown)]);

    expect(notifications.scheduled, hasLength(1));
    expect(notifications.cancelledEarly, isEmpty);
    expect(notifications.cancelledStarting, isEmpty);
    expect(notifications.cancelledAll, isEmpty);
    expect(notifications.shown, isEmpty);
  });

  test('a vanished alert (scratched bout) loses its pending notifications and keys', () async {
    final a = testAlert();
    final b = testAlert(id: 13308);
    await coordinator().reconcile([a, b]);

    await coordinator().reconcile([b]);

    expect(notifications.cancelledAll, [a.fight.id]);
    expect(preferences.getKeys().where((key) => key.contains('.${a.fight.id}.')), isEmpty);
    expect(preferences.getKeys().where((key) => key.contains('.${b.fight.id}.')), hasLength(1));
  });

  test('up next cancels the early reminder and notifies once across refreshes and restarts', () async {
    await coordinator().reconcile([testAlert()]);
    final upNext = testAlert(previousOverAt: DateTime.utc(2026, 12, 5, 17, 50));

    await coordinator().reconcile([upNext]);
    await coordinator().reconcile([upNext]);
    await coordinator().reconcile([upNext]); // fresh coordinator = simulated restart

    expect(notifications.upNext, hasLength(1));
    expect(notifications.cancelledEarly, contains(upNext.fight.id));
    expect(preferences.getBool('night_ko.notified.up_next.13307.2026-12-05T17:50:00.000Z'), isTrue);

    // A corrected milestone is a new key: notify again, once.
    final corrected = testAlert(previousOverAt: DateTime.utc(2026, 12, 5, 17, 52));
    await coordinator().reconcile([corrected]);
    await coordinator().reconcile([corrected]);
    expect(notifications.upNext, hasLength(2));
  });

  test('no up next without previous_fight_over_at; starting soon still notifies once after up next', () async {
    await coordinator().reconcile([testAlert()]);
    expect(notifications.upNext, isEmpty);

    await coordinator().reconcile([testAlert(previousOverAt: DateTime.utc(2026, 12, 5, 17, 50))]);
    final soon = testAlert(
      state: TimingState.startingSoon,
      openedAt: DateTime.utc(2026, 12, 5, 17, 58),
      previousOverAt: DateTime.utc(2026, 12, 5, 17, 50),
    );
    await coordinator().reconcile([soon]);
    await coordinator().reconcile([soon]);
    expect(notifications.upNext, hasLength(1));
    expect(notifications.shown, hasLength(1));

    await coordinator().reconcile([
      testAlert(state: TimingState.live, previousOverAt: DateTime.utc(2026, 12, 5, 17, 50)),
    ]);
    expect(notifications.cancelledStarting, [soon.fight.id]); // live clears the shared dynamic slot
    expect(notifications.upNext, hasLength(1));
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

  test('a moved remind_at reschedules once under the same ID, including a move back', () async {
    final t1 = testAlert(); // segment 18:00, 15 min → 17:45
    final t2 = testAlert(segmentStart: DateTime.utc(2026, 12, 5, 17, 50)); // TBA → Prelims1, or a fight-day shift
    await coordinator().reconcile([t1]);
    await coordinator().reconcile([t2]);
    await coordinator().reconcile([t2]);

    expect(notifications.scheduled.map((alert) => alert.remindAt), [t1.remindAt, t2.remindAt]);
    expect(notifications.pending, {earlyNotificationId(t1.fight.id): t2.remindAt}); // nothing left at T1

    await coordinator().reconcile([t1]);
    expect(notifications.pending, {earlyNotificationId(t1.fight.id): t1.remindAt});
  });

  test('early reminder text never shows a raw TBA segment', () {
    expect(earlyReminderBody(testAlert()), startsWith('Main card reminder for Israel Adesanya vs Roman Kopylov.'));
    expect(
      earlyReminderBody(testAlert(segment: 'TBA')),
      startsWith('Event reminder for Israel Adesanya vs Roman Kopylov.'),
    );
  });

  test('notification IDs are stable positive 31-bit values', () {
    expect(earlyNotificationId(13307), earlyNotificationId(13307));
    expect(startingSoonNotificationId(13307), greaterThan(earlyNotificationId(13307)));
    expect(startingSoonNotificationId(13307), lessThan(1 << 31));
  });

  test('with push on, up next and starting soon cancel the early reminder but show nothing', () async {
    await preferences.setBool(AlertCoordinator.pushEnabledKey, true);
    final over = DateTime.utc(2026, 12, 5, 17, 50);
    final opened = DateTime.utc(2026, 12, 5, 18, 3);
    await coordinator().reconcile([testAlert(previousOverAt: over)]);
    await coordinator().reconcile([testAlert(state: TimingState.startingSoon, openedAt: opened)]);

    expect(notifications.upNext, isEmpty);
    expect(notifications.shown, isEmpty);
    expect(notifications.scheduled, isEmpty);
    expect(notifications.cancelledEarly, [13307, 13307]);
    // Keys are still recorded, so turning push off later doesn't replay a stale signal.
    await preferences.setBool(AlertCoordinator.pushEnabledKey, false);
    await coordinator().reconcile([testAlert(state: TimingState.startingSoon, openedAt: opened)]);
    expect(notifications.shown, isEmpty);

    await preferences.setBool(AlertCoordinator.pushEnabledKey, true);
    await coordinator().reconcile([testAlert(state: TimingState.live)]);
    await coordinator().reconcile([testAlert(state: TimingState.finished)]);
    expect(notifications.cancelledStarting, [13307]);
    expect(notifications.cancelledAll, [13307]);
  });
}

final class FakeNotifications implements AlertNotificationService {
  bool enabled = true;
  final scheduled = <FightAlert>[];
  final shown = <FightAlert>[];
  final upNext = <FightAlert>[];
  final cancelledEarly = <int>[];
  final cancelledStarting = <int>[];
  final cancelledAll = <int>[];
  int permissionRequests = 0;

  /// Pending early reminders by notification ID; scheduling an existing ID replaces it, as the plugin does.
  final pending = <int, DateTime>{};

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
  Future<void> scheduleEarly(FightAlert alert) async {
    scheduled.add(alert);
    pending[earlyNotificationId(alert.fight.id)] = alert.remindAt;
  }

  @override
  Future<void> showStartingSoon(FightAlert alert) async => shown.add(alert);
  @override
  Future<void> showUpNext(FightAlert alert) async => upNext.add(alert);
  @override
  Future<void> cancelEarly(int fightId) async {
    cancelledEarly.add(fightId);
    pending.remove(earlyNotificationId(fightId));
  }

  @override
  Future<void> cancelStartingSoon(int fightId) async => cancelledStarting.add(fightId);
  @override
  Future<void> cancelAll(int fightId) async {
    cancelledAll.add(fightId);
    pending.remove(earlyNotificationId(fightId));
  }
}

FightAlert testAlert({
  int id = 13307,
  int minutes = 15,
  TimingState state = TimingState.scheduled,
  DateTime? openedAt,
  DateTime? previousOverAt,
  String segment = 'Main',
  DateTime? segmentStart,
}) {
  segmentStart ??= DateTime.utc(2026, 12, 5, 18);
  final fight = Fight(
    id: id,
    eventId: 1352,
    fightOrder: 1,
    status: state == TimingState.finished ? 'Final' : 'Upcoming',
    cardSegment: segment,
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
    previousFightOverAt: previousOverAt,
  );
  return FightAlert(
    fight: fight,
    reminderMinutes: minutes,
    remindAt: segmentStart.subtract(Duration(minutes: minutes)),
  );
}
