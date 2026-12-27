import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFFF3E6C8);
  static const bgDeep = Color(0xFFE4D2A8);
  static const ink = Color(0xFF16324F);
  static const muted = Color(0xFF5C6B78);
  static const card = Color(0xFFF7EED8);
  static const line = Color(0xFFD7C49A);
  static const teal = Color(0xFF1F6F8B);
  static const tealDark = Color(0xFF16324F);
  static const coral = Color(0xFFE25B4A);
  static const gold = Color(0xFFD4A24A);
  static const goldDark = Color(0xFFA67C2D);
  static const heart = Color(0xFFE25B4A);
  static const play = Color(0xFF16324F);
  static const playDark = Color(0xFF0E2236);
  static const navy = Color(0xFF16324F);
  static const navyDeep = Color(0xFF0E2236);
  static const parchment = Color(0xFFF3E6C8);
  static const rope = Color(0xFFC4A06A);
  static const ropeDark = Color(0xFF8C6A3A);
  static const sea = Color(0xFFD9E4EA);
  static const island = Color(0xFFE8D7B0);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Nunito',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.navy,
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

TextStyle chartCaption({double size = 13, Color color = AppColors.navy}) {
  return TextStyle(
    fontFamily: 'Nunito',
    fontWeight: FontWeight.w800,
    fontSize: size,
    color: color,
    letterSpacing: 0.4,
  );
}
