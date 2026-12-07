import 'fight_alert.dart';
import 'notification_access.dart';

abstract interface class AlertNotificationService {
  Future<bool> get isEnabled;

  Future<NotificationAccess> access();

  Future<NotificationAccess> requestPermissions();

  Future<void> refreshTimeZone();

  Future<void> scheduleEarly(FightAlert alert);

  Future<void> showStartingSoon(FightAlert alert);

  /// Shares the starting-soon slot: a later starting-soon notification replaces it in place.
  Future<void> showUpNext(FightAlert alert);

  Future<void> cancelEarly(int fightId);

  Future<void> cancelStartingSoon(int fightId);

  Future<void> cancelAll(int fightId);
}
