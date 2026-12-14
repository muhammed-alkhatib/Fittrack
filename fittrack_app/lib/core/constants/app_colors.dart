import 'package:flutter/material.dart';

/// Centralized color palette for FitTrack's Deep Midnight + Tactile 3D
/// Claymorphism design system.
///
/// Educational note: Keeping all semantic color tokens in one class ensures
/// visual consistency across screens and prevents hardcoded hex duplication.
class AppColors {
  AppColors._();

  // 60% Primary Deep Midnight Canvas
  static const Color primaryBackground = Color(0xFF090D16);

  // 30% Tactile Clay Surfaces (layered from dark base to elevated card)
  static const Color surface = Color(0xFF131A2B);
  static const Color surfaceElevated = Color(0xFF1A233A);
  static const Color surfacePressed = Color(0xFF0E1422);

  // Claymorphism 3D lighting tokens: subtle top-left highlight & deep drop shadow
  static const Color clayHighlight = Color(0x24FFFFFF);
  static const Color clayBorder = Color(0x1E9EB3D8);
  static const Color clayShadowDark = Color(0xCC03050A);
  static const Color clayShadowGlowLime = Color(0x2AD8F946);
  static const Color clayShadowGlowRed = Color(0x2AFF3B4E);

  // 10% High-contrast Fitness Accents (7% Lime action/completion, 3% Red focus/alert)
  static const Color accentLime = Color(0xFFD8F946);
  static const Color accentRed = Color(0xFFFF3B4E);

  // Typography hierarchy
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color mutedText = Color(0xFF9AA5BD);
}
