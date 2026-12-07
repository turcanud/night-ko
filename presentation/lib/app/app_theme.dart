import 'package:material_ui/material_ui.dart';

ThemeData buildNightKoTheme() {
  const scheme = ColorScheme.dark(
    primary: Color(0xFFFF5148),
    onPrimary: Colors.white,
    secondary: Color(0xFFFFB74D),
    onSecondary: Color(0xFF1B1000),
    surface: Color(0xFF15171C),
    onSurface: Color(0xFFF5F5F5),
    surfaceContainerHighest: Color(0xFF22252C),
    error: Color(0xFFFF8A80),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF0B0C0F),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0B0C0F),
      foregroundColor: Colors.white,
      centerTitle: false,
      elevation: 0,
      titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 0.5),
    ),
    cardTheme: const CardThemeData(
      color: Color(0xFF15171C),
      elevation: 0,
      margin: EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: Color(0xFF2B2E36)),
      ),
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
      titleLarge: TextStyle(fontWeight: FontWeight.w800),
      titleMedium: TextStyle(fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(height: 1.35),
      bodyMedium: TextStyle(height: 1.35),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? scheme.primary : null,
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Color(0xFF15171C),
      indicatorColor: Color(0xFF512522),
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w600)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
