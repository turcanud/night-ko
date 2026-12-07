import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:presentation/app/session_gate.dart';
import 'package:presentation/core/config/flavors.dart';
import 'package:presentation/features/card/presentation/widgets/fight_list_tile.dart';
import 'package:presentation/features/home/presentation/pages/main_shell.dart';
import 'package:presentation/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  BindingBase.debugZoneErrorsAreFatal = true;
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('loads the real organization and fight card with Firebase startup', (tester) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.clear();

    await app.main();
    await tester.pumpAndSettle();

    expect(find.byType(SessionGate), findsOneWidget);
    expect(Firebase.apps, isNotEmpty);
    expect(FirebaseCrashlytics.instance.isCrashlyticsCollectionEnabled, F.enableCrashReporting);

    await tester.tap(find.text('Ultimate Fighting Championship'));
    await tester.pumpAndSettle();

    expect(find.byType(MainShell), findsOneWidget);
    // Between cards the backend answers 404 "No upcoming event": the empty state, never an error.
    final hasCard = find.byType(FightListTile).evaluate().isNotEmpty;
    expect(hasCard || find.text('No upcoming event').evaluate().isNotEmpty, isTrue);
    expect(find.text('Fight card unavailable'), findsNothing);
  });
}
