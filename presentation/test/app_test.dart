import 'package:common/config/api_url.dart';
import 'package:presentation/core/config/flavors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => F.appFlavor = Flavor.app_dev);

  test('resolves known flavors and defaults missing or unknown values to dev', () {
    expect(resolveFlavor(null), Flavor.app_dev);
    expect(resolveFlavor(''), Flavor.app_dev);
    expect(resolveFlavor('unknown'), Flavor.app_dev);
    for (final flavor in Flavor.values) {
      expect(resolveFlavor(flavor.name), flavor);
    }
  });

  test('only dev disables crash reporting', () {
    for (final flavor in Flavor.values) {
      F.appFlavor = flavor;
      expect(F.enableCrashReporting, flavor != Flavor.app_dev);
      expect(F.enableLogging, flavor == Flavor.app_dev);
    }
  });

  test('uses the backend API compile-time configuration', () {
    expect(ApiUrl.base, isNotEmpty);
    expect(ApiUrl.parse(ApiUrl.base)?.isAbsolute, isTrue);
  });
}
