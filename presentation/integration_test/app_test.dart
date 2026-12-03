import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:presentation/core/config/flavors.dart';
import 'package:presentation/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('starts the selected flavor with Firebase', (tester) async {
    await app.main();
    await tester.pumpAndSettle();

    expect(find.text('Hello ${F.title}'), findsOneWidget);
    expect(Firebase.apps, isNotEmpty);
    expect(FirebaseCrashlytics.instance.isCrashlyticsCollectionEnabled, F.enableCrashReporting);
  });
}
