import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Colors, spacing, and theme for BH Hub. Brand colors come from the wireframes.
class AppTheme {
  AppTheme._();

  // Brand colors.
  static const Color blue = Color(0xFF1F4E78);
  static const Color blueDark = Color(0xFF143755);
  static const Color blueLight = Color(0xFFE3EDF7);
  static const Color accent = Color(0xFFC55A11);
  static const Color accentLight = Color(0xFFFBEBDD);

  // Surfaces and text.
  static const Color background = Color(0xFFF4F7FB);
  static const Color border = Color(0xFFDDE5EE);
  static const Color ink = Color(0xFF1B2A33);
  static const Color muted = Color(0xFF5F6F7A);

  // Status colors, each with a light tint for backgrounds.
  static const Color paid = Color(0xFF2E7D32);
  static const Color paidLight = Color(0xFFE6F4EA);
  // Darker amber: the old value was 3.3:1 on the chip background; this is 4.8:1.
  static const Color unpaid = Color(0xFF946000);
  static const Color unpaidLight = Color(0xFFFFF3D6);
  static const Color overdue = Color(0xFFC62828);
  static const Color overdueLight = Color(0xFFFDE8E8);

  // Shape and depth.
  static const double radius = 16;
  static const double radiusSmall = 12;

  static const List<BoxShadow> softShadow = [
    BoxShadow(color: Color(0x14102A43), blurRadius: 14, offset: Offset(0, 4)),
  ];

  static const LinearGradient headerGradient = LinearGradient(
    colors: [blue, blueDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Slightly lighter than the header so the balance card stays distinct from
  /// the navy header above it.
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF2C6396), blue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: blue, primary: blue);
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusSmall),
    );
    const buttonText = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: blue,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 50),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: blue,
          side: const BorderSide(color: blue, width: 1.2),
          minimumSize: const Size(64, 50),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: blue,
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: Colors.white,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: blueLight,
        height: 68,
        elevation: 3,
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE6ECF2),
        thickness: 1,
        space: 1,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
