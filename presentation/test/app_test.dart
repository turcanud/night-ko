import 'package:common/api_url.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:presentation/app.dart';
import 'package:presentation/flavors.dart';

void main() {
  tearDown(() => F.appFlavor = Flavor.app_dev);

  group('resolveFlavor', () {
    test('defaults missing and unknown values to dev', () {
      expect(resolveFlavor(null), Flavor.app_dev);
      expect(resolveFlavor(''), Flavor.app_dev);
      expect(resolveFlavor('unknown'), Flavor.app_dev);
    });

    test('resolves every native flavor', () {
      for (final flavor in Flavor.values) {
        expect(resolveFlavor(flavor.name), flavor);
      }
    });
  });

  test('only dev enables development behavior', () {
    for (final flavor in Flavor.values) {
      F.appFlavor = flavor;

      expect(F.showFlavorBanner, flavor == Flavor.app_dev);
      expect(F.enableLogging, flavor == Flavor.app_dev);
      expect(F.enableCrashReporting, flavor != Flavor.app_dev);
    }
  });

  test('selects the API URL for the active flavor', () {
    F.appFlavor = Flavor.app_dev;
    expect(F.apiBaseUrl, ApiUrl.parse(ApiUrl.dev));
    F.appFlavor = Flavor.app_test;
    expect(F.apiBaseUrl, ApiUrl.parse(ApiUrl.test));
    F.appFlavor = Flavor.app_prod;
    expect(F.apiBaseUrl, ApiUrl.parse(ApiUrl.prod));
  });

  testWidgets('dev shows its flavor banner and home page', (tester) async {
    F.appFlavor = Flavor.app_dev;

    await tester.pumpWidget(const App());

    expect(find.byWidgetPredicate((widget) => widget is Banner && widget.message == 'app_dev'), findsOneWidget);
    expect(find.text('Hello Night KO Dev'), findsOneWidget);
  });

  testWidgets('test and prod hide their flavor banners', (tester) async {
    for (final flavor in [Flavor.app_test, Flavor.app_prod]) {
      F.appFlavor = flavor;

      await tester.pumpWidget(App(key: ValueKey(flavor)));

      expect(find.byWidgetPredicate((widget) => widget is Banner && widget.message == flavor.name), findsNothing);
      expect(find.text('Hello ${F.title}'), findsOneWidget);
    }
  });
}
