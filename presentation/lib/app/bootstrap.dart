import 'dart:async';

import 'package:common/logging/logger.dart';
import 'package:data/app_info/local_app_info_repository.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/flavors.dart';
import '../features/home/presentation/providers/app_info_provider.dart';
import 'app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  F.appFlavor = resolveFlavor(appFlavor);
  await Firebase.initializeApp();

  final crashlytics = FirebaseCrashlytics.instance;
  await crashlytics.setCrashlyticsCollectionEnabled(F.enableCrashReporting);
  await crashlytics.setCustomKey('flavor', F.name);

  FlutterError.onError = (details) {
    if (F.enableLogging) FlutterError.presentError(details);
    if (F.enableCrashReporting) {
      unawaited(crashlytics.recordFlutterFatalError(details));
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    consoleLog('$error\n$stack');
    if (F.enableCrashReporting) {
      unawaited(crashlytics.recordError(error, stack, fatal: true));
    }
    return true;
  };

  runZonedGuarded<void>(
    () => runApp(
      ProviderScope(
        overrides: [appInfoRepositoryProvider.overrideWithValue(LocalAppInfoRepository(appName: F.title))],
        child: const App(),
      ),
    ),
    (error, stack) {
      consoleLog('$error\n$stack');
      if (F.enableCrashReporting) {
        unawaited(crashlytics.recordError(error, stack, fatal: true));
      }
    },
  );
}
