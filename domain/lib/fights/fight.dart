import '../core/json.dart';
import 'fighter.dart';

enum TimingState {
  scheduled,
  startingSoon,
  live,
  finished,
  unknown;

  static TimingState parse(String value) => switch (value) {
    'scheduled' => scheduled,
    'starting_soon' => startingSoon,
    'live' => live,
    'finished' => finished,
    _ => unknown,
  };

  String toJson() => switch (this) {
    scheduled => 'scheduled',
    startingSoon => 'starting_soon',
    live => 'live',
    finished => 'finished',
    unknown => 'unknown',
  };
}

final class Fight {
  Fight({
    required this.id,
    required this.eventId,
    required this.fightOrder,
    required this.status,
    required this.cardSegment,
    required this.cardSegmentStartTime,
    required this.cardSegmentBroadcaster,
    required this.weightClass,
    required this.possibleRounds,
    required List<Fighter> fighters,
    required this.resultMethod,
    required this.endingRound,
    required this.endingTime,
    required this.fightOpenAt,
    required this.startedAt,
    required this.fightOverAt,
    required this.completedAt,
    required this.timingState,
    this.previousFightOverAt,
  }) : fighters = List.unmodifiable(fighters);

  factory Fight.fromJson(Map<String, dynamic> json) => Fight(
    id: Json.required<int>(json, 'id'),
    eventId: Json.required<int>(json, 'event_id'),
    fightOrder: Json.required<int>(json, 'fight_order'),
    status: Json.required<String>(json, 'status'),
    cardSegment: Json.required<String>(json, 'card_segment'),
    cardSegmentStartTime: Json.dateTime(json, 'card_segment_start_time'),
    cardSegmentBroadcaster: Json.optional<String>(json, 'card_segment_broadcaster'),
    weightClass: Json.optional<String>(json, 'weight_class'),
    possibleRounds: Json.optional<int>(json, 'possible_rounds'),
    fighters: [for (final fighter in Json.mapList(json, 'fighters')) Fighter.fromJson(fighter)],
    resultMethod: Json.optional<String>(json, 'result_method'),
    endingRound: Json.optional<int>(json, 'ending_round'),
    endingTime: Json.optional<String>(json, 'ending_time'),
    fightOpenAt: Json.optionalDateTime(json, 'fight_open_at'),
    startedAt: Json.optionalDateTime(json, 'started_at'),
    fightOverAt: Json.optionalDateTime(json, 'fight_over_at'),
    completedAt: Json.optionalDateTime(json, 'completed_at'),
    timingState: TimingState.parse(Json.required<String>(json, 'timing_state')),
    previousFightOverAt: Json.optionalDateTime(json, 'previous_fight_over_at'),
  );

  final int id;
  final int eventId;
  final int fightOrder;
  final String status;
  final String cardSegment;
  final DateTime cardSegmentStartTime;
  final String? cardSegmentBroadcaster;
  final String? weightClass;
  final int? possibleRounds;
  final List<Fighter> fighters;
  final String? resultMethod;
  final int? endingRound;
  final String? endingTime;
  final DateTime? fightOpenAt;
  final DateTime? startedAt;
  final DateTime? fightOverAt;
  final DateTime? completedAt;
  final TimingState timingState;

  /// `fight_over_at` of the bout before this one; set means this fight is up next (~9 min before round 1).
  final DateTime? previousFightOverAt;

  /// Cards weeks out have no segments yet; the API sends `TBA` with the event start as segment start.
  bool get segmentTba => cardSegment == 'TBA';

  bool get isUpNext => timingState == TimingState.scheduled && previousFightOverAt != null;

  String get matchup => fighters.isEmpty ? 'Fight $id' : fighters.map((fighter) => fighter.name).join(' vs ');

  String get timingLabel {
    final normalized = status.toLowerCase();
    if (normalized == 'cancelled' || normalized == 'canceled') return 'Cancelled';
    if (isUpNext) return 'Up next';
    return switch (timingState) {
      TimingState.scheduled => 'Scheduled',
      TimingState.startingSoon => 'Starting soon',
      TimingState.live => 'Live',
      TimingState.finished => 'Finished',
      TimingState.unknown => status,
    };
  }

  String? get resultLabel {
    if (timingState != TimingState.finished) return null;
    final winner = fighters.where((fighter) => fighter.outcome?.toLowerCase() == 'win').firstOrNull;
    final details = [?resultMethod, if (endingRound != null) 'R$endingRound', ?endingTime].join(' · ');
    return [if (winner != null) '${winner.name} wins', if (details.isNotEmpty) details].join(' · ');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'event_id': eventId,
    'fight_order': fightOrder,
    'status': status,
    'card_segment': cardSegment,
    'card_segment_start_time': Json.dateToJson(cardSegmentStartTime),
    'card_segment_broadcaster': cardSegmentBroadcaster,
    'weight_class': weightClass,
    'possible_rounds': possibleRounds,
    'fighters': [for (final fighter in fighters) fighter.toJson()],
    'result_method': resultMethod,
    'ending_round': endingRound,
    'ending_time': endingTime,
    'fight_open_at': fightOpenAt == null ? null : Json.dateToJson(fightOpenAt!),
    'started_at': startedAt == null ? null : Json.dateToJson(startedAt!),
    'fight_over_at': fightOverAt == null ? null : Json.dateToJson(fightOverAt!),
    'completed_at': completedAt == null ? null : Json.dateToJson(completedAt!),
    'timing_state': timingState.toJson(),
    'previous_fight_over_at': previousFightOverAt == null ? null : Json.dateToJson(previousFightOverAt!),
  };
}
