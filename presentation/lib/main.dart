import 'dart:async';

import 'package:common/logger.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'flavors.dart';

Future<void> main() async {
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

  runZonedGuarded<void>(() => runApp(const App()), (error, stack) {
    consoleLog('$error\n$stack');
    if (F.enableCrashReporting) {
      unawaited(crashlytics.recordError(error, stack, fatal: true));
    }
  });
}
