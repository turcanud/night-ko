import '../core/json.dart';
import '../fights/fight.dart';

final class FightAlert {
  const FightAlert({required this.fight, required this.reminderMinutes, required this.remindAt});

  factory FightAlert.fromJson(Map<String, dynamic> json) {
    final reminderMinutes = Json.required<int>(json, 'reminder_minutes');
    if (reminderMinutes < 0 || reminderMinutes > 180) {
      throw const FormatException('reminder_minutes must be between 0 and 180');
    }
    return FightAlert(
      fight: Fight.fromJson(Json.map(json['fight'], 'fight')),
      reminderMinutes: reminderMinutes,
      remindAt: Json.dateTime(json, 'remind_at'),
    );
  }

  final Fight fight;
  final int reminderMinutes;
  final DateTime remindAt;

  String get reminderLabel => switch ((reminderMinutes, fight.segmentTba)) {
    (0, true) => 'At event start',
    (0, false) => 'At ${fight.cardSegment} start',
    (_, true) => '$reminderMinutes min before event start',
    _ => '$reminderMinutes min before ${fight.cardSegment}',
  };

  Map<String, dynamic> toJson() => {
    'fight': fight.toJson(),
    'reminder_minutes': reminderMinutes,
    'remind_at': Json.dateToJson(remindAt),
  };
}
