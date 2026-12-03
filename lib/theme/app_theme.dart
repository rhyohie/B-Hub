import 'package:flutter/material.dart';

/// Colors and theme taken from the BH Hub wireframes.
class AppTheme {
  static const Color blue = Color(0xFF1F4E78);
  static const Color accent = Color(0xFFC55A11);
  static const Color background = Color(0xFFF7F9FC);
  static const Color border = Color(0xFFB8C4D0);
  static const Color muted = Color(0xFF5A6B73);
  static const Color paid = Color(0xFF2E7D32);
  static const Color unpaid = Color(0xFFE0A100);
  static const Color overdue = Color(0xFFC62828);

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
      scaffoldBackgroundColor: background,
    );
  }
}
