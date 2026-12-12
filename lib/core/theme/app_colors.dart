import 'package:flutter/material.dart';

abstract class AppColors {
  // Brand / Primary Palette
  static const Color primary = Color(0xFF0860F5);
  static const Color primaryHover = Color(0xFFFFB91F);
  static const Color primaryTint = Color(0xFFE8F2FF);
  static const Color primaryHighLight = Color(0xFFFFE494);

  // Neutral / Background Palette (Dark Mode First for Obsidian feel)
  static const Color appBG = Color(0xFFF5F8FF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSecondary = Color(0xFFEEF2F9);
  static const Color scrim = Color(0xFF172443);

  // Text Colors
  static const Color textPrimary = Color(0xFF142348);
  static const Color textSecondaryDark = Color(0xFF66718A);
  static const Color textPrimaryLight = Color(0xFF8D97AA);
  static const Color textSecondaryLight = Color(0xFFFFFFFF);

  // Status & Accents
  static const Color success = Color(0xFF2ED573);
  static const Color warning = Color(0xFFFFA502);
  static const Color error = Color(0xFFFF4757);

  // Node Type Colors for Mind Map
  static const Color nodeScreenshot = Color(0xFFFF6B6B);
  static const Color nodePdf = Color(0xFF4D96FF);
  static const Color nodeLink = Color(0xFF6BCB77);
  static const Color nodeNote = Color(0xFFFFD93D);
}
