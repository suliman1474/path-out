import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFFF3E6CF);
  static const bgDeep = Color(0xFFE7D3B0);
  static const ink = Color(0xFF1C2A36);
  static const muted = Color(0xFF6E6256);
  static const card = Color(0xFFFFF8EE);
  static const line = Color(0xFFE4D2B6);
  static const teal = Color(0xFF1AA39A);
  static const tealDark = Color(0xFF0E7C76);
  static const coral = Color(0xFFE25B4A);
  static const gold = Color(0xFFF0B429);
  static const goldDark = Color(0xFFC88812);
  static const heart = Color(0xFFE24B5A);
  static const play = Color(0xFF2FBF71);
  static const playDark = Color(0xFF1E8F52);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Nunito',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      surface: AppColors.bg,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
      fontFamily: 'Nunito',
    ),
  );
}

TextStyle gameTitle({double size = 42, Color color = AppColors.ink}) {
  return TextStyle(
    fontFamily: 'Fredoka',
    fontWeight: FontWeight.w700,
    fontSize: size,
    height: 1,
    color: color,
    letterSpacing: 0.2,
  );
}
