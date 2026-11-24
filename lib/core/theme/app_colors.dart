import 'package:flutter/material.dart';

enum AppVisualTheme { light, twilight, dark, autoTime, system }

class AppColors {
  static const String activePalette = 'nature';

  // --- Konstanta Tema Nature Fresh / Light (Gaya Gambar Baru) ---
  static const Color natureDarkBackground = Color(0xFF070E17);
  static const Color natureDarkSurface = Color(0xFF0C1929);
  static const Color natureDarkSurfaceElevated = Color(0xFF132338);
  static const Color natureDarkTextSecondary = Color(0xFF8FAFC6);
  static const Color natureDarkTextMuted = Color(0xFF4D6C85);
  static const Color natureDarkBorder = Color(0xFF162D44);
  static const Color natureDarkBorderGlow = Color(0xFF00D2FF);

  // --- Konstanta Tema Sore / Senja (Warm Twilight) ---
  static const Color twilightBackground = Color(0xFF1A1426);
  static const Color twilightSurface = Color(0xFF241C35);
  static const Color twilightSurfaceElevated = Color(0xFF312647);
  static const Color twilightTextSecondary = Color(0xFFD4C2E8);
  static const Color twilightTextMuted = Color(0xFF937FB0);
  static const Color twilightBorder = Color(0xFF433360);
  static const Color twilightBorderGlow = Color(0xFFFF9F43);
  static const Color twilightShadow = Color(0xFF110C1A);

  static bool isTwilight = false;

  static AppVisualTheme resolveEffectiveTheme(
    AppVisualTheme preference, {
    DateTime? now,
  }) {
    if (preference == AppVisualTheme.autoTime) {
      final dt = now ?? DateTime.now();
      final totalMinutes = dt.hour * 60 + dt.minute;
      if (totalMinutes >= 360 && totalMinutes < 900) {
        return AppVisualTheme.light;
      }
      if (totalMinutes >= 900 && totalMinutes < 1110) {
        return AppVisualTheme.twilight;
      }
      return AppVisualTheme.dark;
    }
    return preference;
  }

  static ThemeMode toFlutterThemeMode(
    AppVisualTheme preference, {
    DateTime? now,
  }) {
    final effective = resolveEffectiveTheme(preference, now: now);
    switch (effective) {
      case AppVisualTheme.light:
        return ThemeMode.light;
      case AppVisualTheme.twilight:
      case AppVisualTheme.dark:
        return ThemeMode.dark;
      case AppVisualTheme.system:
      case AppVisualTheme.autoTime:
        return ThemeMode.system;
    }
  }

  static void applyVisualTheme(
    AppVisualTheme preference, {
    DateTime? now,
  }) {
    final effective = resolveEffectiveTheme(preference, now: now);
    isTwilight = effective == AppVisualTheme.twilight;
    if (isTwilight) {
      darkBackground = twilightBackground;
      darkSurface = twilightSurface;
      darkSurfaceElevated = twilightSurfaceElevated;
      darkTextSecondary = twilightTextSecondary;
      darkTextMuted = twilightTextMuted;
      darkBorder = twilightBorder;
      darkBorderGlow = twilightBorderGlow;
      tactileDarkSurface = twilightSurface;
      tactileDarkBorder = twilightBorder;
      tactileDarkShadow = twilightShadow;
    } else {
      darkBackground = natureDarkBackground;
      darkSurface = natureDarkSurface;
      darkSurfaceElevated = natureDarkSurfaceElevated;
      darkTextSecondary = natureDarkTextSecondary;
      darkTextMuted = natureDarkTextMuted;
      darkBorder = natureDarkBorder;
      darkBorderGlow = natureDarkBorderGlow;
      tactileDarkSurface = natureDarkSurface;
      tactileDarkBorder = natureDarkBorder;
      tactileDarkShadow = const Color(0xFF050B13);
    }
  }
  static const Color natureLightBackground = Color(0xFFF1F8F5);
  static const Color natureLightSurface = Color(0xFFFFFFFF);
  static const Color natureLightSurfaceElevated = Color(0xFFE8F4EE);
  static const Color naturePrimary = Color(
    0xFF22C55E,
  ); // Hijau Daun Segar (Mulai Review)
  static const Color naturePrimaryPressed = Color(0xFF16A34A);
  static const Color natureAccent = Color(0xFF00D2FF); // Biru Langit / Maskot
  static const Color natureLightTextPrimary = Color(0xFF132A1E);
  static const Color natureLightTextSecondary = Color(0xFF527564);
  static const Color natureLightTextMuted = Color(0xFF8BA798);
  static const Color natureLightBorder = Color(0xFFDEEDE5);
  static const Color natureTactileShadow = Color(0xFF15803D);

  static Color darkBackground = natureDarkBackground;
  static Color darkSurface = natureDarkSurface;
  static Color darkSurfaceElevated = natureDarkSurfaceElevated;
  static Color primary = naturePrimary;
  static Color primaryPressed = naturePrimaryPressed;
  static Color accent = natureAccent;
  static Color darkTextSecondary = natureDarkTextSecondary;
  static Color darkTextMuted = natureDarkTextMuted;
  static Color darkBorder = natureDarkBorder;
  static Color darkBorderGlow = natureDarkBorderGlow;
  static Color lightBackground = natureLightBackground;
  static Color lightSurfaceElevated = natureLightSurfaceElevated;
  static Color lightPrimary = naturePrimary;
  static Color lightTextPrimary = natureLightTextPrimary;
  static Color lightTextSecondary = natureLightTextSecondary;
  static Color lightTextMuted = natureLightTextMuted;
  static Color lightBorder = natureLightBorder;
  static Color ratingGood = naturePrimary;
  static Color ratingEasy = natureAccent;
  static Color tactileGreen = naturePrimary;
  static Color tactileGreenShadow = natureTactileShadow;
  static Color tactileDarkSurface = natureDarkSurface;
  static Color tactileDarkBorder = natureDarkBorder;
  static Color tactileDarkShadow = const Color(0xFF050B13);

  // --- Konstanta Statis Tetap ---
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFFF4B72); // Cyber Candy Red
  static const Color warning = Color(0xFFFF9500); // Flame Orange
  static const Color success = Color(0xFF00E599); // Emerald Green

  static const Color ratingAgain = Color(0xFFFF4B72); // Red
  static const Color ratingHard = Color(0xFFFF9500); // Orange

  static const Color cyberCyan = Color(0xFF00D2FF);
  static const Color cyberCyanGlow = Color(0x5900D2FF);
  static const Color cyberEmerald = Color(0xFF00E599);
  static const Color cyberEmeraldGlow = Color(0x5900E599);

  static const Color tactileBlue = Color(0xFF00D2FF);
  static const Color tactileBlueShadow = Color(0xFF008FB8);
  static const Color tactileOrange = Color(0xFFFF9500);
  static const Color tactileOrangeShadow = Color(0xFFCC7700);
  static const Color tactileRed = Color(0xFFFF4B72);
  static const Color tactileRedShadow = Color(0xFFCC3355);
  static const Color tactileYellow = Color(0xFFFFD600);
  static const Color tactileYellowShadow = Color(0xFFCCA800);
  static const Color tactilePurple = Color(0xFFB55FE6);
  static const Color tactilePurpleShadow = Color(0xFF8D40B8);
}
