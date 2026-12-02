// ignore_for_file: constant_identifier_names

enum Flavor { app_dev, app_test, app_prod }

class F {
  static late final Flavor appFlavor;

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
}
