import 'package:domain/alerts/alert_notification_service.dart';
import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/core/json.dart';
import 'package:domain/fights/fight.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class AlertCoordinator {
  const AlertCoordinator(this._notifications, this._preferences, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Set by push registration; read after `reload()` so the Workmanager isolate sees the same value.
  static const pushEnabledKey = 'night_ko.push_enabled';

  final AlertNotificationService _notifications;
  final SharedPreferences _preferences;
  final DateTime Function() _clock;

  /// [alerts] must be the device's full alert list: fights not in it (deleted, or scratched server-side)
  /// lose their dedup keys and pending notifications.
  Future<void> reconcile(List<FightAlert> alerts, {bool reschedule = false}) async {
    // The Workmanager isolate writes dedup keys behind this instance's in-memory cache.
    // ponytail: no cross-isolate lock; a foreground and background reconcile in the same instant can still both notify.
    await _preferences.reload();
    final ids = {for (final alert in alerts) '${alert.fight.id}'};
    final vanished = <String>{};
    for (final key in _preferences.getKeys()) {
      final parts = key.split('.'); // night_ko.<scheduled|notified>.<kind>.<fightId>.<timestamp>
      if (parts.length < 4 || parts[0] != 'night_ko' || !const {'scheduled', 'notified'}.contains(parts[1])) continue;
      if (ids.contains(parts[3])) continue;
      await _preferences.remove(key);
      vanished.add(parts[3]);
    }
    for (final id in vanished) {
      final fightId = int.tryParse(id);
      if (fightId != null) await _notifications.cancelAll(fightId);
    }
    for (final alert in alerts) {
      await _reconcile(alert, reschedule: reschedule);
    }
  }

  Future<void> _reconcile(FightAlert alert, {required bool reschedule}) async {
    final fight = alert.fight;
    switch (fight.timingState) {
      case TimingState.scheduled when fight.previousFightOverAt != null:
        await _notifications.cancelEarly(fight.id);
        final key = _dynamicKey('up_next', fight.id, fight.previousFightOverAt!);
        await _notifyOnce(key, () => _notifications.showUpNext(alert));
      case TimingState.scheduled:
        await _scheduleEarly(alert, reschedule: reschedule);
      case TimingState.startingSoon:
        await _notifications.cancelEarly(fight.id);
        final openedAt = fight.fightOpenAt;
        if (openedAt == null) return;
        await _notifyOnce(
          _dynamicKey('starting_soon', fight.id, openedAt),
          () => _notifications.showStartingSoon(alert),
        );
      case TimingState.live:
        await _notifications.cancelEarly(fight.id);
        await _notifications.cancelStartingSoon(fight.id);
      case TimingState.finished:
        await _notifications.cancelAll(fight.id);
      case TimingState.unknown:
        // A state this build doesn't know must not wipe the user's reminders; it just sends nothing new.
        break;
    }
  }

  /// Shows a dynamic notification once per [key]. A denied permission does not consume the key.
  /// With push on, the server sends it instead and only the key is recorded, so nothing shows twice.
  Future<void> _notifyOnce(String key, Future<void> Function() show) async {
    if (_preferences.getBool(key) ?? false) return;
    if (!(_preferences.getBool(pushEnabledKey) ?? false)) {
      if (!await _notifications.isEnabled) return;
      await show();
    }
    await _preferences.setBool(key, true);
  }

  Future<void> _scheduleEarly(FightAlert alert, {required bool reschedule}) async {
    final fightId = alert.fight.id;
    if (!alert.remindAt.isAfter(_clock().toUtc())) {
      await _notifications.cancelEarly(fightId);
      return;
    }
    final key = _earlyKey(alert);
    if (!reschedule && (_preferences.getBool(key) ?? false)) return;
    if (!await _notifications.isEnabled) return;
    if (reschedule) await _notifications.cancelEarly(fightId);
    // Same notification ID, so a moved remind_at replaces the pending reminder.
    await _notifications.scheduleEarly(alert);
    await _preferences.setBool(key, true);
    // Forget earlier times, or moving back to one of them would look already scheduled.
    final prefix = 'night_ko.scheduled.early.$fightId.';
    for (final old in _preferences.getKeys().where((k) => k.startsWith(prefix) && k != key).toList()) {
      await _preferences.remove(old);
    }
  }

  Future<void> updateReminder(FightAlert alert) async {
    await _notifications.cancelEarly(alert.fight.id);
    await _reconcile(alert, reschedule: true);
  }

  Future<void> remove(int fightId) => _notifications.cancelAll(fightId);

  static String _earlyKey(FightAlert alert) =>
      'night_ko.scheduled.early.${alert.fight.id}.${Json.dateToJson(alert.remindAt)}';

  static String _dynamicKey(String kind, int fightId, DateTime at) =>
      'night_ko.notified.$kind.$fightId.${Json.dateToJson(at)}';
}
