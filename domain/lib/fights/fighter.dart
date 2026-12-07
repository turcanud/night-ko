import '../core/json.dart';

final class FighterRecord {
  const FighterRecord({required this.wins, required this.losses, required this.draws, required this.noContests});

  factory FighterRecord.fromJson(Map<String, dynamic> json) => FighterRecord(
    wins: Json.required<int>(json, 'wins'),
    losses: Json.required<int>(json, 'losses'),
    draws: Json.required<int>(json, 'draws'),
    noContests: Json.required<int>(json, 'no_contests'),
  );

  final int wins;
  final int losses;
  final int draws;
  final int noContests;

  String get display {
    final base = '$wins-$losses-$draws';
    return noContests == 0 ? base : '$base, $noContests NC';
  }

  Map<String, dynamic> toJson() => {'wins': wins, 'losses': losses, 'draws': draws, 'no_contests': noContests};
}

final class Fighter {
  const Fighter({
    required this.id,
    required this.name,
    required this.nickname,
    required this.country,
    required this.countryCode,
    required this.record,
    required this.corner,
    required this.outcome,
  });

  factory Fighter.fromJson(Map<String, dynamic> json) => Fighter(
    id: Json.required<int>(json, 'id'),
    name: Json.required<String>(json, 'name'),
    nickname: Json.optional<String>(json, 'nickname'),
    country: Json.optional<String>(json, 'country'),
    countryCode: Json.optional<String>(json, 'country_code'),
    record: switch (json['record']) {
      null => null,
      final value => FighterRecord.fromJson(Json.map(value, 'record')),
    },
    corner: Json.optional<String>(json, 'corner'),
    outcome: Json.optional<String>(json, 'outcome'),
  );

  final int id;
  final String name;
  final String? nickname;
  final String? country;
  final String? countryCode;
  final FighterRecord? record;
  final String? corner;
  final String? outcome;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'nickname': nickname,
    'country': country,
    'country_code': countryCode,
    'record': record?.toJson(),
    'corner': corner,
    'outcome': outcome,
  };
}
