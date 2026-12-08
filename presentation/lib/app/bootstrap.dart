import 'dart:async';

import 'package:common/logging/logger.dart';
import 'package:data/device/device_identity_service.dart';
import 'package:data/notifications/local_alert_notification_service.dart';
import 'package:data/notifications/push_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/flavors.dart';
import 'app.dart';
import 'app_providers.dart';
import 'background_refresh.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  F.appFlavor = resolveFlavor(appFlavor);
  await Firebase.initializeApp();

  final crashlytics = FirebaseCrashlytics.instance;
  await crashlytics.setCrashlyticsCollectionEnabled(F.enableCrashReporting);
  await crashlytics.setCustomKey('flavor', F.name);

  FlutterError.onError = (details) {
    if (F.enableLogging) FlutterError.presentError(details);
    if (F.enableCrashReporting) unawaited(crashlytics.recordFlutterFatalError(details));
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    consoleLog('$error\n$stack');
    if (F.enableCrashReporting) unawaited(crashlytics.recordError(error, stack, fatal: true));
    return true;
  };

  final preferences = await SharedPreferences.getInstance();
  final deviceId = await DeviceIdentityService(preferences).getOrCreate();
  final notifications = LocalAlertNotificationService();
  await notifications.initialize();
  try {
    await showPushInForeground(notifications);
  } catch (error) {
    consoleLog('Push unavailable: $error');
  }
  try {
    await configureBackgroundRefresh();
  } catch (error) {
    consoleLog('Background refresh unavailable: $error');
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        deviceIdProvider.overrideWithValue(deviceId),
        alertNotificationServiceProvider.overrideWithValue(notifications),
      ],
      child: const App(),
    ),
  );
}
