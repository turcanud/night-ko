import 'package:domain/fights/fight.dart';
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
}
