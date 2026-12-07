import '../core/json.dart';
import '../fights/fight.dart';

final class FightEvent {
  FightEvent({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.startTime,
    required this.timeZone,
    required this.status,
    required this.liveFightId,
    required this.liveRoundNumber,
    required this.liveRoundElapsedTime,
    required this.city,
    required this.state,
    required this.country,
    required this.countryCode,
    required this.venue,
    required this.syncedAt,
    required List<Fight> fights,
  }) : fights = List.unmodifiable(fights);

  factory FightEvent.fromJson(Map<String, dynamic> json) => FightEvent(
    id: Json.required<int>(json, 'id'),
    organizationId: Json.required<int>(json, 'organization_id'),
    name: Json.required<String>(json, 'name'),
    startTime: Json.dateTime(json, 'start_time'),
    timeZone: Json.required<String>(json, 'time_zone'),
    status: Json.required<String>(json, 'status'),
    liveFightId: Json.optional<int>(json, 'live_fight_id'),
    liveRoundNumber: Json.optional<int>(json, 'live_round_number'),
    liveRoundElapsedTime: Json.optional<String>(json, 'live_round_elapsed_time'),
    city: Json.optional<String>(json, 'city'),
    state: Json.optional<String>(json, 'state'),
    country: Json.optional<String>(json, 'country'),
    countryCode: Json.optional<String>(json, 'country_code'),
    venue: Json.optional<String>(json, 'venue'),
    syncedAt: Json.dateTime(json, 'synced_at'),
    fights: [for (final fight in Json.mapList(json, 'fights')) Fight.fromJson(fight)],
  );

  final int id;
  final int organizationId;
  final String name;
  final DateTime startTime;
  final String timeZone;
  final String status;
  final int? liveFightId;
  final int? liveRoundNumber;
  final String? liveRoundElapsedTime;
  final String? city;
  final String? state;
  final String? country;
  final String? countryCode;
  final String? venue;
  final DateTime syncedAt;
  final List<Fight> fights;

  String get location => [city, state, country].where((value) => value != null && value.isNotEmpty).join(', ');

  String get broadcasters => fights
      .map((fight) => fight.cardSegmentBroadcaster)
      .where((value) => value != null && value.isNotEmpty)
      .toSet()
      .join(' · ');

  Map<String, dynamic> toJson() => {
    'id': id,
    'organization_id': organizationId,
    'name': name,
    'start_time': Json.dateToJson(startTime),
    'time_zone': timeZone,
    'status': status,
    'live_fight_id': liveFightId,
    'live_round_number': liveRoundNumber,
    'live_round_elapsed_time': liveRoundElapsedTime,
    'city': city,
    'state': state,
    'country': country,
    'country_code': countryCode,
    'venue': venue,
    'synced_at': Json.dateToJson(syncedAt),
    'fights': [for (final fight in fights) fight.toJson()],
  };
}
