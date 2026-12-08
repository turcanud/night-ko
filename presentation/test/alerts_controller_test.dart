import 'package:data/alerts/alert_coordinator.dart';
import 'package:data/cache/local_cache.dart';
import 'package:domain/fights/fight.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presentation/app/alerts_controller.dart';
import 'package:presentation/app/app_providers.dart';
import 'package:presentation/app/session_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_doubles.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  late FakeApi api;
  late FakeNotifications notifications;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    api = FakeApi();
    notifications = FakeNotifications();
  });

  test('multiple idempotent selections, editing, deletion, and failed-mutation rollback', () async {
    final container = testContainer(preferences: preferences, api: api, notifications: notifications);
    addTearDown(container.dispose);
    final controller = container.read(alertsControllerProvider.notifier);
    final first = testFight();
    final second = testFight(id: 13308, order: 2);
    api.fights[second.id] = second;

    expect(await controller.saveAlert(first), isNull);
    expect(await controller.saveAlert(second), isNull);
    expect(container.read(alertsControllerProvider).alerts, hasLength(2));
    expect(notifications.permissionRequests, 1);

    final original = container.read(alertsControllerProvider).alerts.singleWhere((alert) => alert.fight.id == first.id);
    expect(await controller.saveReminder(original, 30), isNull);
    expect(api.alerts, hasLength(2));
    expect(api.alerts[first.id]?.reminderMinutes, 30);

    api.failNextPut = true;
    final failed = testFight(id: 13309);
    expect(await controller.saveAlert(failed), 'PUT failed');
    expect(container.read(alertsControllerProvider).alerts.map((alert) => alert.fight.id), isNot(contains(failed.id)));

    api.failNextDelete = true;
    expect(await controller.saveAlert(second, selected: false), 'DELETE failed');
    expect(container.read(alertsControllerProvider).alerts.map((alert) => alert.fight.id), contains(second.id));

    expect(await controller.saveAlert(first, selected: false), isNull);
    expect(api.alerts.keys, [second.id]);
    expect(notifications.cancelled, contains(first.id));
  });

  test('cached alerts and selected organization survive container recreation', () async {
    final firstContainer = testContainer(preferences: preferences, api: api, notifications: notifications);
    await firstContainer.read(alertsControllerProvider.notifier).saveAlert(testFight());
    await firstContainer.read(sessionControllerProvider.notifier).selectOrganization('ufc');
    await Future<void>.delayed(Duration.zero);
    firstContainer.dispose();

    final restartedApi = FakeApi();
    final restarted = testContainer(preferences: preferences, api: restartedApi, notifications: notifications);
    addTearDown(restarted.dispose);
    expect(restarted.read(alertsControllerProvider).alerts.single.fight.id, 13307);
    expect(restarted.read(alertsControllerProvider).isStale, isTrue);
    expect(restarted.read(sessionControllerProvider).selectedOrganization, 'ufc');

    restartedApi.failAlerts = true;
    await restarted.read(alertsControllerProvider.notifier).refresh();
    expect(restarted.read(alertsControllerProvider).alerts, hasLength(1));
    expect(restarted.read(alertsControllerProvider).isStale, isTrue);
    expect(LocalCache(preferences).readAlerts()?.value.single.reminderMinutes, 15);
  });

  test('finished fights reject new selection and DELETE 404 reconciles local state', () async {
    final container = testContainer(preferences: preferences, api: api, notifications: notifications);
    addTearDown(container.dispose);
    final controller = container.read(alertsControllerProvider.notifier);

    expect(await controller.saveAlert(testFight(state: TimingState.finished)), 'Finished fights cannot be selected.');
    await controller.saveAlert(testFight());
    api.alerts.clear();
    expect(await controller.saveAlert(testFight(), selected: false), isNull);
    expect(container.read(alertsControllerProvider).alerts, isEmpty);
  });

  test('resume reconcile before alerts load keeps pending reminders', () async {
    // Alerts not loaded yet (no or unreadable cache) but reminders are scheduled from an earlier run.
    const key = 'night_ko.scheduled.early.13307.2026-12-05T17:45:00.000Z';
    await preferences.setBool(key, true);
    final container = testContainer(preferences: preferences, api: api, notifications: notifications);
    addTearDown(container.dispose);

    final controller = container.read(alertsControllerProvider.notifier);

    await controller.reconcileAfterTimeZoneChange();
    api.failAlerts = true;
    await controller.refresh(); // offline: still never loaded
    await controller.reconcileAfterTimeZoneChange();

    expect(notifications.cancelled, isEmpty);
    expect(preferences.getBool(key), isTrue);

    api.failAlerts = false;
    await controller.refresh(); // loaded (empty server list): now pruning is correct
    expect(notifications.cancelled, [13307]);
  });

  test('the push token registers only after permission is granted, once per start', () async {
    notifications.enabled = false;
    final container = testContainer(
      preferences: preferences,
      api: api,
      notifications: notifications,
      pushTokens: () => Stream.value('token-1'),
    );
    addTearDown(container.dispose);
    final status = container.read(notificationStatusProvider.notifier);

    await status.refresh();
    await pumpEventQueue();
    expect(api.pushTokens, isEmpty);

    notifications.enabled = true;
    await status.request();
    await status.refresh();
    await pumpEventQueue();
    expect(api.pushTokens, ['token-1']);
    expect(preferences.getBool(AlertCoordinator.pushEnabledKey), isTrue);
  });
}
