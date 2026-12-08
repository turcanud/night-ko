import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/events/fight_event.dart';
import 'package:domain/fights/fight.dart';
import 'package:domain/organizations/organization.dart';
import 'package:test/test.dart';

final fighterJson = {
  'id': 3051,
  'name': 'Israel Adesanya',
  'nickname': 'The Last Stylebender',
  'country': 'Nigeria',
  'country_code': 'NGR',
  'record': {'wins': 24, 'losses': 6, 'draws': 0, 'no_contests': 0},
  'corner': 'Red',
  'outcome': null,
};

final fightJson = {
  'id': 13307,
  'event_id': 1352,
  'fight_order': 1,
  'status': 'Upcoming',
  'card_segment': 'Main',
  'card_segment_start_time': '2026-12-05T18:00:00Z',
  'card_segment_broadcaster': 'Paramount+',
  'weight_class': 'Middleweight',
  'possible_rounds': 5,
  'fighters': [fighterJson],
  'result_method': null,
  'ending_round': null,
  'ending_time': null,
  'fight_open_at': null,
  'started_at': null,
  'fight_over_at': null,
  'completed_at': null,
  'timing_state': 'scheduled',
};

final eventJson = {
  'id': 1352,
  'organization_id': 1,
  'name': 'UFC Fight Night: Adesanya vs Kopylov',
  'start_time': '2026-12-05T18:00:00Z',
  'time_zone': 'America/New_York',
  'status': 'Upcoming',
  'live_fight_id': null,
  'live_round_number': null,
  'live_round_elapsed_time': null,
  'city': null,
  'state': null,
  'country': 'United States',
  'country_code': 'US',
  'venue': null,
  'synced_at': '2026-12-04T12:00:00Z',
  'fights': [fightJson],
};

void main() {
  test('parses real-shaped organization, upcoming event, and alert', () {
    final organization = Organization.fromJson({'slug': 'ufc', 'name': 'Ultimate Fighting Championship'});
    final event = FightEvent.fromJson(eventJson);
    final alert = FightAlert.fromJson({
      'fight': fightJson,
      'reminder_minutes': 15,
      'remind_at': '2026-12-05T17:45:00Z',
    });

    expect(organization.name, 'Ultimate Fighting Championship');
    expect(event.fights.single.fighters.single.record?.display, '24-6-0');
    expect(event.startTime.isUtc, isTrue);
    expect(event.startTime, DateTime.utc(2026, 12, 5, 18));
    expect(alert.remindAt, DateTime.utc(2026, 12, 5, 17, 45));
    expect(FightEvent.fromJson(event.toJson()).syncedAt, event.syncedAt);
  });

  test('parses a finished event with nullable and result fields', () {
    final finishedFight = {
      ...fightJson,
      'status': 'Final',
      'card_segment_broadcaster': null,
      'weight_class': null,
      'possible_rounds': null,
      'fighters': [
        {...fighterJson, 'outcome': 'Win'},
      ],
      'result_method': 'Decision (unanimous)',
      'ending_round': 5,
      'ending_time': '00:00',
      'fight_open_at': '2026-12-05T17:53:00Z',
      'started_at': '2026-12-05T18:01:00Z',
      'fight_over_at': '2026-12-05T18:31:00Z',
      'completed_at': '2026-12-05T18:32:00Z',
      'timing_state': 'finished',
    };
    final event = FightEvent.fromJson({
      ...eventJson,
      'status': 'Finished',
      'fights': [finishedFight],
    });

    expect(event.fights.single.timingState, TimingState.finished);
    expect(event.fights.single.resultLabel, contains('Israel Adesanya wins'));
    expect(event.fights.single.resultLabel, contains('Decision (unanimous)'));
    expect(event.fights.single.completedAt, DateTime.utc(2026, 12, 5, 18, 32));
  });

  test('fails useful validation and preserves unknown timing states', () {
    expect(() => FightEvent.fromJson({...eventJson, 'start_time': null}), throwsFormatException);
    expect(
      () => FightAlert.fromJson({'fight': fightJson, 'reminder_minutes': 181, 'remind_at': 'bad'}),
      throwsFormatException,
    );
    final fight = Fight.fromJson({...fightJson, 'timing_state': 'future_state'});
    expect(fight.timingState, TimingState.unknown);
    expect(fight.toJson()['timing_state'], 'unknown');
  });

  test('previous_fight_over_at: absent or null keeps scheduled, set makes it up next', () {
    expect(Fight.fromJson(fightJson).previousFightOverAt, isNull);
    expect(Fight.fromJson({...fightJson, 'previous_fight_over_at': null}).isUpNext, isFalse);

    final upNext = Fight.fromJson({...fightJson, 'previous_fight_over_at': '2026-12-05T15:10:46Z'});
    expect(upNext.previousFightOverAt, DateTime.utc(2026, 12, 5, 15, 10, 46));
    expect(upNext.timingLabel, 'Up next');
    expect(Fight.fromJson(upNext.toJson()).previousFightOverAt, upNext.previousFightOverAt);

    final finished = Fight.fromJson({
      ...fightJson,
      'previous_fight_over_at': '2026-12-05T15:10:46Z',
      'timing_state': 'finished',
    });
    expect(finished.isUpNext, isFalse);
  });

  test('TBA segments label reminders against the event start', () {
    FightAlert alert(String segment, int minutes) => FightAlert.fromJson({
      'fight': {...fightJson, 'card_segment': segment},
      'reminder_minutes': minutes,
      'remind_at': '2026-12-12T20:45:00Z',
    });
    expect(alert('TBA', 15).fight.segmentTba, isTrue);
    expect(alert('TBA', 15).reminderLabel, '15 min before event start');
    expect(alert('TBA', 0).reminderLabel, 'At event start');
    expect(alert('Prelims1', 15).reminderLabel, '15 min before Prelims1');
    expect(alert('Prelims1', 0).reminderLabel, 'At Prelims1 start');
  });
}
