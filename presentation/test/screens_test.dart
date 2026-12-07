import 'package:data/cache/local_cache.dart';
import 'package:domain/fights/fight.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:presentation/features/alerts/presentation/pages/alerts_screen.dart';
import 'package:presentation/features/card/presentation/pages/event_card_screen.dart';
import 'package:presentation/features/home/presentation/pages/main_shell.dart';
import 'package:presentation/features/organizations/presentation/pages/organizations_screen.dart';
import 'package:presentation/app/session_controller.dart';
import 'package:presentation/features/card/presentation/providers/event_controller.dart';
import 'package:presentation/core/formatting/date_format.dart';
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

  Future<ProviderContainer> pumpScreen(WidgetTester tester, Widget screen) async {
    final container = testContainer(preferences: preferences, api: api, notifications: notifications);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: screen),
      ),
    );
    return container;
  }

  testWidgets('organizations show loading and useful error states', (tester) async {
    await pumpScreen(tester, const OrganizationsScreen());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final errorContainer = testContainer(preferences: preferences, api: api, notifications: notifications);
    addTearDown(errorContainer.dispose);
    api.failOrganizations = true;
    await errorContainer.read(sessionControllerProvider.notifier).refresh();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: errorContainer,
        child: const MaterialApp(home: OrganizationsScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Organizations unavailable'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('next-event 404 renders an empty state with retry', (tester) async {
    api.nextEvent = null;
    final container = testContainer(preferences: preferences, api: api, notifications: notifications);
    addTearDown(container.dispose);
    await container.read(sessionControllerProvider.notifier).selectOrganization('ufc');
    await container.read(eventControllerProvider.notifier).refresh(loadNext: true);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EventCardScreen()),
      ),
    );

    expect(find.text('No upcoming event'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('fight selection saves the default reminder and updates the switch', (tester) async {
    await LocalCache(preferences).writeEvent(testEvent(), testNow);
    await pumpScreen(tester, const EventCardScreen());

    expect(find.text('Israel Adesanya vs Roman Kopylov'), findsOneWidget);
    expect(find.textContaining('24-6-0'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(api.alerts[13307]?.reminderMinutes, 15);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.text('15 min before Main'), findsOneWidget);
    expect(find.text('${formatLocalTime(DateTime.utc(2026, 12, 5, 18), use24h: false)} · Paramount+'), findsOneWidget);
  });

  testWidgets('alerts list edits state and deletion requires confirmation', (tester) async {
    await LocalCache(preferences).writeAlerts([testAlert()], testNow);
    api.alerts[13307] = testAlert();
    await pumpScreen(tester, AlertsScreen(onBrowseCard: () {}));

    expect(find.text('Israel Adesanya vs Roman Kopylov'), findsOneWidget);
    expect(find.text('Card reminder: ${formatLocalDateTime(testAlert().remindAt, use24h: false)}'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete alert'));
    await tester.pumpAndSettle();
    expect(find.text('Delete fight alert?'), findsOneWidget);
    expect(api.alerts, hasLength(1));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(api.alerts, isEmpty);
    expect(find.text('No fight alerts yet'), findsOneWidget);
  });

  testWidgets('finished fights remain readable but disable new selection', (tester) async {
    await LocalCache(preferences).writeEvent(testEvent(fights: [testFight(state: TimingState.finished)]), testNow);
    await pumpScreen(tester, const EventCardScreen());

    expect(find.text('Finished'), findsOneWidget);
    expect(find.textContaining('Decision (unanimous)'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
  });

  test('alerts sort upcoming by reminder time, finished last', () {
    final finished = testAlert(id: 1, state: TimingState.finished);
    final late = testAlert(id: 2, minutes: 5);
    final early = testAlert(id: 3, minutes: 60);
    expect(sortAlerts([finished, late, early]).map((alert) => alert.fight.id), [3, 2, 1]);
  });

  testWidgets('alerts tab badges active alerts and the empty state leads to the card', (tester) async {
    await LocalCache(preferences).writeEvent(testEvent(), testNow);
    await LocalCache(preferences).writeAlerts([], testNow);
    await pumpScreen(tester, const MainShell());
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);

    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse fight card'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(Badge), matching: find.text('1')), findsOneWidget);
  });

  testWidgets('change organization returns to the organization list', (tester) async {
    await LocalCache(preferences).writeEvent(testEvent(), testNow);
    await LocalCache(preferences).writeAlerts([], testNow);
    final container = await pumpScreen(tester, const MainShell());
    await container.read(sessionControllerProvider.notifier).selectOrganization('ufc');

    await tester.tap(find.byTooltip('Change organization'));
    await tester.pumpAndSettle();
    expect(container.read(sessionControllerProvider).selectedOrganization, isNull);
    expect(LocalCache(preferences).selectedOrganization, isNull);
  });

  testWidgets('jump button scrolls the live fight into view', (tester) async {
    final fights = [
      for (var order = 1; order <= 8; order++)
        testFight(id: order, order: order, state: order == 8 ? TimingState.live : TimingState.scheduled),
    ];
    await LocalCache(preferences).writeEvent(testEvent(fights: fights), testNow);
    await pumpScreen(tester, const EventCardScreen());
    expect(find.text('Live').hitTestable(), findsNothing);

    await tester.tap(find.text('Jump to live fight'));
    await tester.pumpAndSettle();
    expect(find.text('Live').hitTestable(), findsOneWidget);
  });

  testWidgets('alert tiles flag passed reminders, hide editing when finished, and presets save', (tester) async {
    // testNow is 17:00 UTC; the segment starts 18:00, so a 120 min reminder (16:00) has passed.
    final passed = testAlert(minutes: 120);
    final finished = testAlert(id: 2, minutes: 120, state: TimingState.finished);
    await LocalCache(preferences).writeAlerts([passed, finished], testNow);
    api.alerts[passed.fight.id] = passed;
    api.alerts[finished.fight.id] = finished;
    await pumpScreen(tester, AlertsScreen(onBrowseCard: () {}));

    expect(find.text('120 min before Main · reminder time has passed'), findsOneWidget);
    expect(find.text('120 min before Main'), findsOneWidget); // finished: no "passed" noise
    expect(find.text('Edit reminder'), findsOneWidget); // only the unfinished alert

    await tester.tap(find.text('Edit reminder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 min'));
    await tester.pumpAndSettle();
    expect(api.alerts[passed.fight.id]?.reminderMinutes, 30);
  });

  testWidgets('TBA bouts sit under a CARD TBA header, never a raw TBA', (tester) async {
    await LocalCache(preferences).writeEvent(
      testEvent(
        fights: [
          testFight(),
          testFight(id: 2, segment: 'TBA'),
        ],
      ),
      testNow,
    );
    await pumpScreen(tester, const EventCardScreen());

    expect(find.text('MAIN'), findsOneWidget);
    expect(find.text('CARD TBA'), findsOneWidget);
    expect(find.text('TBA'), findsNothing);
  });
}
