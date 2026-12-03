import 'package:common/config/api_url.dart';
import 'package:domain/app_info/app_info.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:presentation/app/app.dart';
import 'package:presentation/core/config/flavors.dart';
import 'package:presentation/features/home/presentation/providers/app_info_provider.dart';

Widget buildTestApp({Key? key}) => ProviderScope(
  overrides: [appInfoProvider.overrideWithValue(AppInfo(name: F.title))],
  child: App(key: key),
);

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

  testWidgets('dev shows its home page', (tester) async {
    F.appFlavor = Flavor.app_dev;

    await tester.pumpWidget(buildTestApp());

    expect(find.text('Hello Night KO Dev'), findsOneWidget);
    expect(find.byType(Banner), findsNothing);
  });

  testWidgets('test and prod show their home pages', (tester) async {
    for (final flavor in [Flavor.app_test, Flavor.app_prod]) {
      F.appFlavor = flavor;

      await tester.pumpWidget(buildTestApp(key: ValueKey(flavor)));
      await tester.pumpAndSettle();

      expect(find.text('Hello ${F.title}'), findsOneWidget);
    }
  });
}
