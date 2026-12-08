import 'package:domain/fights/fight.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presentation/app/session_controller.dart';
import 'package:presentation/features/card/presentation/providers/event_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_doubles.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads finished event 1323 even when a next-event refresh is active', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final api = FakeApi();
    final finishedFight = testFight(state: TimingState.finished);
    api.events[1323] = testEvent(id: 1323, status: 'Finished', fights: [finishedFight]);
    final container = testContainer(preferences: preferences, api: api);
    addTearDown(container.dispose);
    await container.read(sessionControllerProvider.notifier).selectOrganization('ufc');
    final controller = container.read(eventControllerProvider.notifier);

    final nextRefresh = controller.refresh(loadNext: true);
    final eventRefresh = controller.refresh(eventId: 1323);
    await Future.wait([nextRefresh, eventRefresh]);

    final state = container.read(eventControllerProvider);
    expect(state.event?.id, 1323);
    expect(state.event?.status, 'Finished');
    expect(state.event?.fights.single.timingState, TimingState.finished);
    expect(state.event?.fights.single.resultMethod, 'Decision (unanimous)');
    expect(state.error, isNull);
  });

  group('a finished next event', () {
    late FakeApi api;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      api = FakeApi()..nextEvent = testEvent(id: 1352);
      container = testContainer(preferences: await SharedPreferences.getInstance(), api: api);
      await container.read(sessionControllerProvider.notifier).selectOrganization('ufc');
    });
    tearDown(() => container.dispose());

    EventState state() => container.read(eventControllerProvider);
    EventController controller() => container.read(eventControllerProvider.notifier);

    test('advances to the following card on the next refresh', () async {
      await controller().refresh(loadNext: true);
      api.events[1352] = testEvent(id: 1352, status: 'Final');
      api.nextEvent = testEvent(id: 1349);
      api.nextCalls = 0;

      await controller().refresh();

      expect(state().event?.id, 1349);
      expect(api.nextCalls, 1);
      expect(state().error, isNull);
    });

    test('stays without an error when no later card exists (404)', () async {
      await controller().refresh(loadNext: true);
      api.events[1352] = testEvent(id: 1352, status: 'FINAL');
      api.nextEvent = null;

      await controller().refresh();

      expect(state().event?.id, 1352);
      expect(state().isEmpty, isFalse);
      expect(state().error, isNull);
    });

    test('stays and reports other failures', () async {
      await controller().refresh(loadNext: true);
      api.events[1352] = testEvent(id: 1352, status: 'Final');
      api.failNext = true;

      await controller().refresh();

      expect(state().event?.id, 1352);
      expect(state().error, 'Offline');
    });

    test('an event opened by ID never advances', () async {
      api.events[1352] = testEvent(id: 1352, status: 'Final');
      api.nextEvent = testEvent(id: 1349);
      await controller().refresh(loadNext: true); // app start races the deep link
      await controller().refresh(eventId: 1352);
      api.nextCalls = 0;

      await controller().refresh();
      await controller().refresh();

      expect(state().event?.id, 1352);
      expect(api.nextCalls, 0);
    });
  });
}
