import 'package:flutter/material.dart';

class AppColors {
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color alternate;

  final Color primaryBackground;
  final Color secondaryBackground;

  final Color primaryText;
  final Color secondaryText;

  final Color accent1;
  final Color accent2;
  final Color accent3;
  final Color accent4;

  final Color success;
  final Color warning;
  final Color error;
  final Color info;

  // Couleurs supplémentaires pour le contraste, suivant la convention "on" de Material Design.
  final Color onPrimary; // Texte/icônes sur 'primary'
  final Color onSecondary; // Texte/icônes sur 'secondary'
  final Color onTertiary; // Texte/icônes sur 'tertiary'
  final Color onError; // Texte/icônes sur 'error'
  final Color onBackground; // Texte/icônes sur 'primaryBackground'
  final Color
  onSurface; // Texte/icônes sur 'secondaryBackground' (souvent la surface des Cards, Dialogs)

  const AppColors({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.alternate,
    required this.primaryBackground,
    required this.secondaryBackground,
    required this.primaryText,
    required this.secondaryText,
    required this.accent1,
    required this.accent2,
    required this.accent3,
    required this.accent4,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    // Couleurs "on"
    required this.onPrimary,
    required this.onSecondary,
    required this.onTertiary,
    required this.onError,
    required this.onBackground,
    required this.onSurface,
  });

  // Palette de couleur Clair
  factory AppColors.firstPalette() {
    return const AppColors(
      // Brand
      primary: Color(0xFF1E3A8A),
      secondary: Color(0xFF3B82F6),
      tertiary: Color(0xFF60A5FA),
      alternate: Color(0xFFE2E8F0),

      // Background
      primaryBackground: Color(0xFFF8FAFC),
      secondaryBackground: Color(0xFFFFFFFF),

      // Text
      primaryText: Color(0xFF0F172A),
      secondaryText: Color(0xFF64748B),

      // Accents
      accent1: Color(0x331E3A8A),
      accent2: Color(0x333B82F6),
      accent3: Color(0x3360A5FA),
      accent4: Color(0xCCFFFFFF),

      // States
      success: Color(0xFF22C55E),
      warning: Color(0xFFF59E0B),
      error: Color(0xFFEF4444),
      info: Color(0xFF0EA5E9),

      // On colors
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onTertiary: Colors.white,
      onError: Colors.white,

      onBackground: Color(0xFF0F172A),
      onSurface: Color(0xFF0F172A),
    );
  }

  //Palette de couleurs sombre
  // Palette sombre
  factory AppColors.secondPalette() {
    return const AppColors(
      // Brand
      primary: Color(0xFF60A5FA),
      secondary: Color(0xFF3B82F6),
      tertiary: Color(0xFF93C5FD),
      alternate: Color(0xFF334155),

      // Background
      primaryBackground: Color(0xFF020817),
      secondaryBackground: Color(0xFF0F172A),

      // Text
      primaryText: Color(0xFFF8FAFC),
      secondaryText: Color(0xFFCBD5E1),

      // Accents
      accent1: Color(0x3360A5FA),
      accent2: Color(0x333B82F6),
      accent3: Color(0x3393C5FD),
      accent4: Color(0xB3000000),

      // States
      success: Color(0xFF4ADE80),
      warning: Color(0xFFFBBF24),
      error: Color(0xFFF87171),
      info: Color(0xFF38BDF8),

      onPrimary: Colors.black,
      onSecondary: Colors.white,
      onTertiary: Colors.black,
      onError: Colors.white,

      onBackground: Color(0xFFF8FAFC),
      onSurface: Color(0xFFF8FAFC),
    );
  }
}
