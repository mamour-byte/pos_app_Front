import 'package:flutter/material.dart';
import 'AppColors.dart';



class AppTheme {
  final AppColors colors;
  final Brightness brightness;

  const AppTheme({required this.colors, required this.brightness});

  // Constructeur pour le premier thème "first"
  factory AppTheme.fromMode(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return AppTheme(
        colors: AppColors.secondPalette(),
        brightness: Brightness.dark,
      );
    } else {
      return AppTheme(
        colors: AppColors.firstPalette(),
        brightness: Brightness.light,
      );
    }
  }


  // Getter pour construire le ThemeData
  ThemeData get themeData {
    final ThemeData base = brightness == Brightness.light
        ? ThemeData.light()
        : ThemeData.dark();

    return base.copyWith(
      useMaterial3: true,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        secondary: colors.secondary,
        onSecondary: colors.onSecondary,
        tertiary: colors.tertiary,
        onTertiary: colors.onTertiary,
        error: colors.error,
        onError: colors.onError,
        background: colors.primaryBackground,
        onBackground: colors.onBackground,
        surface: colors.secondaryBackground,
        // Souvent la couleur des Cards, Dialogs
        onSurface: colors.onSurface,


        primaryContainer: colors.primary.withOpacity(0.1),
        onPrimaryContainer: colors.primaryText,
        // Ou une version plus foncée de colors.primary
        secondaryContainer: colors.secondary.withOpacity(0.1),
        onSecondaryContainer: colors
            .primaryText, // Ou une version plus foncée de colors.secondary
      ),

      // Couleurs directes
      primaryColor: colors.primary,
      scaffoldBackgroundColor: colors.primaryBackground,
      cardColor: colors.secondaryBackground,
      dialogBackgroundColor: colors.secondaryBackground,
      indicatorColor: colors.primary,
      hintColor: colors.secondaryText.withOpacity(0.6),
      dividerColor: colors.alternate.withOpacity(0.5),
      disabledColor: colors.secondaryText.withOpacity(0.4),

      // Thème du texte
      textTheme: base.textTheme.copyWith(
        displayLarge: base.textTheme.displayLarge?.copyWith(
            color: colors.primaryText),
        displayMedium: base.textTheme.displayMedium?.copyWith(
            color: colors.primaryText),
        displaySmall: base.textTheme.displaySmall?.copyWith(
            color: colors.primaryText),
        headlineLarge: base.textTheme.headlineLarge?.copyWith(
            color: colors.primaryText),
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
            color: colors.primaryText),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
            color: colors.primaryText, fontWeight: FontWeight.bold),
        titleLarge: base.textTheme.titleLarge?.copyWith(
            color: colors.primaryText, fontWeight: FontWeight.w600),
        titleMedium: base.textTheme.titleMedium?.copyWith(
            color: colors.primaryText),
        titleSmall: base.textTheme.titleSmall?.copyWith(
            color: colors.secondaryText),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(
            color: colors.primaryText),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(
            color: colors.secondaryText),
        bodySmall: base.textTheme.bodySmall?.copyWith(
            color: colors.secondaryText.withOpacity(0.8)),
        labelLarge: base.textTheme.labelLarge?.copyWith(
            color: colors.onPrimary, fontWeight: FontWeight.bold),
        // Pour les boutons primaires
        labelMedium: base.textTheme.labelMedium?.copyWith(
            color: colors.primaryText),
        labelSmall: base.textTheme.labelSmall?.copyWith(
            color: colors.secondaryText),
      ).apply(
        bodyColor: colors.primaryText,
        displayColor: colors.primaryText,
      ),
    );
  }
// Thème des boutons
}