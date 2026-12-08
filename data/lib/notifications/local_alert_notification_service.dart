import 'dart:io';

import 'package:domain/alerts/alert_notification_service.dart';
import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/alerts/notification_access.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

const fightAlertsChannel = AndroidNotificationChannel(
  'night_ko.fight_alerts',
  'Fight alerts',
  description: 'Card reminders and fight opening alerts',
  importance: Importance.high,
);

int earlyNotificationId(int fightId) => (fightId * 2) & 0x7fffffff;
int startingSoonNotificationId(int fightId) => (fightId * 2 + 1) & 0x7fffffff;

String earlyReminderBody(FightAlert alert) =>
    '${alert.fight.segmentTba ? 'Event' : '${alert.fight.cardSegment} card'} reminder for ${alert.fight.matchup}. '
    'This is not the exact fight start time.';

final class LocalAlertNotificationService implements AlertNotificationService {
  LocalAlertNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  Future<void> initialize() async {
    tz_data.initializeTimeZones();
    await refreshTimeZone();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          defaultPresentAlert: true,
          defaultPresentBanner: true,
          defaultPresentList: true,
          defaultPresentSound: true,
        ),
      ),
    );
    // Created up front so an FCM push that arrives before any local notification lands on it.
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(fightAlertsChannel);
  }

  @override
  Future<void> refreshTimeZone() async {
    final timezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezone.identifier));
  }

  @override
  Future<NotificationAccess> access() async {
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return NotificationAccess(
        enabled: await android?.areNotificationsEnabled() ?? false,
        exactAlarms: await android?.canScheduleExactNotifications() ?? false,
      );
    }
    if (Platform.isIOS) {
      final permissions = await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.checkPermissions();
      return NotificationAccess(enabled: permissions?.isEnabled ?? false, exactAlarms: true);
    }
    return const NotificationAccess(enabled: true, exactAlarms: false);
  }

  @override
  Future<NotificationAccess> requestPermissions() async {
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await android?.requestNotificationsPermission() ?? false;
      if (enabled && !(await android?.canScheduleExactNotifications() ?? false)) {
        await android?.requestExactAlarmsPermission();
      }
    } else if (Platform.isIOS) {
      await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
    return access();
  }

  @override
  Future<bool> get isEnabled async => (await access()).enabled;

  @override
  Future<void> scheduleEarly(FightAlert alert) async {
    final exact = (await access()).exactAlarms;
    final body = earlyReminderBody(alert);
    await _plugin.zonedSchedule(
      id: earlyNotificationId(alert.fight.id),
      title: 'Night KO card reminder',
      body: body,
      scheduledDate: tz.TZDateTime.from(alert.remindAt, tz.local),
      notificationDetails: _details(body),
      androidScheduleMode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> showStartingSoon(FightAlert alert) async {
    final body = '${alert.fight.matchup} — opening/walkouts have begun.';
    await _plugin.show(
      id: startingSoonNotificationId(alert.fight.id),
      title: 'Fight starting soon',
      body: body,
      notificationDetails: _details(body),
    );
  }

  @override
  Future<void> showUpNext(FightAlert alert) async {
    final body = '${alert.fight.matchup} is next — the previous bout just ended.';
    await _plugin.show(
      id: startingSoonNotificationId(alert.fight.id),
      title: 'Up next',
      body: body,
      notificationDetails: _details(body),
    );
  }

  /// Android doesn't display FCM notifications while the app is in the foreground, so show it in the fight's slot.
  Future<void> showPush(RemoteMessage message) async {
    final fightId = int.tryParse('${message.data['fight_id']}');
    final notification = message.notification;
    if (fightId == null || notification == null) return;
    final body = notification.body ?? '';
    await _plugin.show(
      id: startingSoonNotificationId(fightId),
      title: notification.title,
      body: body,
      notificationDetails: _details(body),
    );
  }

  NotificationDetails _details(String body) => NotificationDetails(
    android: AndroidNotificationDetails(
      fightAlertsChannel.id,
      fightAlertsChannel.name,
      channelDescription: fightAlertsChannel.description,
      importance: fightAlertsChannel.importance,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
    ),
    iOS: const DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
    ),
  );

  @override
  Future<void> cancelEarly(int fightId) => _plugin.cancel(id: earlyNotificationId(fightId));

  @override
  Future<void> cancelStartingSoon(int fightId) => _plugin.cancel(id: startingSoonNotificationId(fightId));

  @override
  Future<void> cancelAll(int fightId) async {
    await cancelEarly(fightId);
    await cancelStartingSoon(fightId);
  }
}
