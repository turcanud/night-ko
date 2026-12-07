import 'package:data/cache/local_cache.dart';
import 'package:domain/fights/fight.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:presentation/features/alerts/presentation/pages/alerts_screen.dart';
import 'package:presentation/features/card/presentation/pages/event_card_screen.dart';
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
    expect(find.text('15 min early'), findsOneWidget);
  });

  testWidgets('alerts list edits state and deletion requires confirmation', (tester) async {
    await LocalCache(preferences).writeAlerts([testAlert()], testNow);
    api.alerts[13307] = testAlert();
    await pumpScreen(tester, const AlertsScreen());

    expect(find.text('Israel Adesanya vs Roman Kopylov'), findsOneWidget);
    expect(find.text('Card reminder: ${formatLocalDateTime(testAlert().remindAt)}'), findsOneWidget);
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
}
