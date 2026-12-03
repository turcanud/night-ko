// ignore_for_file: constant_identifier_names

import 'package:common/api_url.dart';

enum Flavor { app_dev, app_test, app_prod }

Flavor resolveFlavor(String? name) =>
    Flavor.values.firstWhere((flavor) => flavor.name == name, orElse: () => Flavor.app_dev);

class F {
  static Flavor appFlavor = Flavor.app_dev;

  static String get name => appFlavor.name;

  static String get title {
    switch (appFlavor) {
      case Flavor.app_dev:
        return 'Night KO Dev';
      case Flavor.app_test:
        return 'Night KO Test';
      case Flavor.app_prod:
        return 'Night KO';
    }
  }

  static bool get showFlavorBanner => appFlavor == Flavor.app_dev;

  static bool get enableLogging => appFlavor == Flavor.app_dev;

  static bool get enableCrashReporting => appFlavor != Flavor.app_dev;

  static Uri? get apiBaseUrl {
    final value = switch (appFlavor) {
      Flavor.app_dev => ApiUrl.dev,
      Flavor.app_test => ApiUrl.test,
      Flavor.app_prod => ApiUrl.prod,
    };
    return ApiUrl.parse(value);
  }
}
