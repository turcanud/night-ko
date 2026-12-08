import 'dart:io';

import 'package:common/logging/logger.dart';
import 'package:data/alerts/alert_coordinator.dart';
import 'package:data/api/night_ko_api_client.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_alert_notification_service.dart';

/// Persists whether the server pushes "Up next" and "Starting soon" for this device.
Future<void> registerPushToken(NightKoApi api, SharedPreferences preferences, String deviceId, String token) async {
  try {
    final enabled = await api.putPushToken(deviceId, token);
    await preferences.setBool(AlertCoordinator.pushEnabledKey, enabled);
    consoleLog('pushEnabled = $enabled');
  } on ApiException catch (error) {
    // 429 or offline: keep the previous value; the next start retries.
    consoleLog('Push token not registered: $error');
  }
}

/// The current FCM token, then every refreshed one.
// The backend sends to FCM registration tokens; register()/onRegistered yield an installation ID instead.
// ignore_for_file: deprecated_member_use
Stream<String> pushTokens() async* {
  final messaging = FirebaseMessaging.instance;
  try {
    final token = await messaging.getToken();
    if (token != null) yield token;
  } catch (error) {
    // iOS has no APNs token yet; onTokenRefresh delivers the FCM token once it does.
    consoleLog('No push token yet: $error');
  }
  yield* messaging.onTokenRefresh;
}

/// FCM displays notification messages on its own only in the background. In the foreground iOS presents
/// them through these options, and Android needs a local notification.
Future<void> showPushInForeground(LocalAlertNotificationService notifications) async {
  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: true, sound: true);
  if (Platform.isAndroid) FirebaseMessaging.onMessage.listen(notifications.showPush);
}
