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
  final Color onPrimary;        // Texte/icônes sur 'primary'
  final Color onSecondary;      // Texte/icônes sur 'secondary'
  final Color onTertiary;       // Texte/icônes sur 'tertiary'
  final Color onError;          // Texte/icônes sur 'error'
  final Color onBackground;     // Texte/icônes sur 'primaryBackground'
  final Color onSurface;        // Texte/icônes sur 'secondaryBackground' (souvent la surface des Cards, Dialogs)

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
      primary: Color(0xFF4B986C),
      secondary: Color(0xFF928163),
      tertiary: Color(0xFF6D604A),
      alternate: Color(0xFFC8D7E4),
      primaryBackground: Color(0xFFF1F4F8),
      secondaryBackground: Color(0xFFFFFFFF),
      primaryText: Color(0xFF0B191E),
      secondaryText: Color(0xFF384E58),
      accent1: Color(0x4D4B986C), // Primary avec ~30% opacité
      accent2: Color(0x4D928163), // Secondary avec ~30% opacité
      accent3: Color(0x4C6D604A), // Tertiary avec ~30% opacité
      accent4: Color(0xCDFFFFFF), // White avec ~80% opacité
      success: Color(0xFF336A4A),
      warning: Color(0xFFF3C344),
      error: Color(0xFFC4454D),
      info: Color(0xFFFFFFFF),    // Souvent utilisé pour le texte sur des fonds colorés (ex: texte sur un bouton 'success')


      onPrimary: Colors.white,
      onSecondary: Colors.white, // Ou kPrimaryText si le contraste est meilleur
      onTertiary: Colors.white,  // Ou kPrimaryText
      onError: Colors.white,
      onBackground: Color(0xFF0B191E), // Équivalent à primaryText, car primaryBackground est clair
      onSurface: Color(0xFF0B191E),    // Équivalent à primaryText, car secondaryBackground (surface) est blanc
    );
  }

  //Palette de couleurs sombre
  // Palette sombre
  factory AppColors.secondPalette() {
    return const AppColors(
      primary: Color(0xFF6FCFA2), // Une version plus claire de #4B986C
      secondary: Color(0xFFD5C1A5), // Version éclaircie de #928163
      tertiary: Color(0xFFB9AD98), // Éclairci de #6D604A
      alternate: Color(0xFF2C3A45), // Un gris-bleuté sombre
      primaryBackground: Color(0xFF0E1417), // Très foncé
      secondaryBackground: Color(0xFF1E2A2F), // Foncé mais contrasté
      primaryText: Color(0xFFE9F2F6), // Texte clair
      secondaryText: Color(0xFFAEBAC1), // Texte secondaire
      accent1: Color(0x4D6FCFA2), // ~30% opacité sur la couleur primaire
      accent2: Color(0x4DD5C1A5),
      accent3: Color(0x4CB9AD98),
      accent4: Color(0xB3000000), // Noir avec ~70% opacité
      success: Color(0xFF4BBE81), // Vert vif
      warning: Color(0xFFF9D768),
      error: Color(0xFFE57373), // Rouge plus doux
      info: Color(0xFFE9F2F6),

      onPrimary: Colors.black, // Texte sur un bouton vert clair
      onSecondary: Colors.black,
      onTertiary: Colors.black,
      onError: Colors.white,
      onBackground: Color(0xFFE9F2F6),
      onSurface: Color(0xFFE9F2F6),
    );

  }



}
