import 'package:flutter/material.dart';

import 'AppColors.dart';
import 'app_metrics.dart';

/// Thème global de l'application.
///
/// Les couleurs proviennent exclusivement de [AppColors] : ce fichier ne fait
/// que structurer la typographie, les formes et les tailles de composants.
class AppTheme {
  final AppColors colors;
  final Brightness brightness;

  const AppTheme({required this.colors, required this.brightness});

  factory AppTheme.fromMode(Brightness brightness) {
    return switch (brightness) {
      Brightness.dark => AppTheme(
        colors: AppColors.secondPalette(),
        brightness: Brightness.dark,
      ),
      Brightness.light => AppTheme(
        colors: AppColors.firstPalette(),
        brightness: Brightness.light,
      ),
    };
  }

  ThemeData get themeData {
    final base = brightness == Brightness.light
        ? ThemeData.light()
        : ThemeData.dark();

    final textTheme = _buildTextTheme(base.textTheme);
    // Pas de couleur figée : chaque bouton applique sa propre couleur de premier plan.
    final buttonLabelStyle = textTheme.labelLarge?.copyWith(color: null);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    OutlineInputBorder fieldBorder({BorderSide? side}) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: side ?? BorderSide.none,
    );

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
        onSurface: colors.onSurface,
        primaryContainer: colors.primary.withValues(alpha: 0.1),
        onPrimaryContainer: colors.primaryText,
        secondaryContainer: colors.secondary.withValues(alpha: 0.1),
        onSecondaryContainer: colors.primaryText,
      ),

      // Couleurs directes conservées telles quelles.
      primaryColor: colors.primary,
      scaffoldBackgroundColor: colors.primaryBackground,
      cardColor: colors.secondaryBackground,
      indicatorColor: colors.primary,
      hintColor: colors.secondaryText.withValues(alpha: 0.6),
      dividerColor: colors.alternate.withValues(alpha: 0.5),
      disabledColor: colors.secondaryText.withValues(alpha: 0.4),

      textTheme: textTheme,

      // ── Boutons : même hauteur et même rayon partout ──────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(64, AppTapTarget.comfortable),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.md,
          ),
          shape: buttonShape,
          elevation: 0,
          textStyle: buttonLabelStyle,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, AppTapTarget.comfortable),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.md,
          ),
          shape: buttonShape,
          textStyle: buttonLabelStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, AppTapTarget.comfortable),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.md,
          ),
          shape: buttonShape,
          textStyle: buttonLabelStyle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, AppTapTarget.standard),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
          shape: buttonShape,
          textStyle: buttonLabelStyle,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(AppTapTarget.standard, AppTapTarget.standard),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),

      // ── Champs de saisie ───────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        border: fieldBorder(),
        enabledBorder: fieldBorder(side: BorderSide(color: colors.alternate)),
        focusedBorder: fieldBorder(
          side: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: fieldBorder(side: BorderSide(color: colors.error)),
        focusedErrorBorder: fieldBorder(
          side: BorderSide(color: colors.error, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md + 2,
        ),
        helperMaxLines: 2,
        errorMaxLines: 2,
      ),

      // ── Surfaces ───────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        showDragHandle: true,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: null),
      ),
      dividerTheme: const DividerThemeData(space: 1, thickness: 1),
      listTileTheme: ListTileThemeData(
        minLeadingWidth: AppTapTarget.standard,
        minVerticalPadding: AppSpace.md,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(color: null),
      ),
    );
  }

  TextTheme _buildTextTheme(TextTheme base) {
    return base
        .copyWith(
          displayLarge: base.displayLarge?.copyWith(color: colors.primaryText),
          displayMedium: base.displayMedium?.copyWith(
            color: colors.primaryText,
          ),
          displaySmall: base.displaySmall?.copyWith(color: colors.primaryText),
          headlineLarge: base.headlineLarge?.copyWith(
            color: colors.primaryText,
            letterSpacing: -0.5,
            height: 1.15,
          ),
          headlineMedium: base.headlineMedium?.copyWith(
            color: colors.primaryText,
            letterSpacing: -0.4,
            height: 1.2,
          ),
          headlineSmall: base.headlineSmall?.copyWith(
            color: colors.primaryText,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.3,
            height: 1.2,
          ),
          titleLarge: base.titleLarge?.copyWith(
            color: colors.primaryText,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
          titleMedium: base.titleMedium?.copyWith(
            color: colors.primaryText,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
          titleSmall: base.titleSmall?.copyWith(
            color: colors.secondaryText,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
          bodyLarge: base.bodyLarge?.copyWith(
            color: colors.primaryText,
            height: 1.45,
          ),
          bodyMedium: base.bodyMedium?.copyWith(
            color: colors.secondaryText,
            height: 1.45,
          ),
          bodySmall: base.bodySmall?.copyWith(
            color: colors.secondaryText.withValues(alpha: 0.8),
            height: 1.4,
          ),
          labelLarge: base.labelLarge?.copyWith(
            color: colors.onPrimary,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
          labelMedium: base.labelMedium?.copyWith(
            color: colors.primaryText,
            fontWeight: FontWeight.w500,
          ),
          labelSmall: base.labelSmall?.copyWith(
            color: colors.secondaryText,
            letterSpacing: 0.2,
          ),
        )
        .apply(bodyColor: colors.primaryText, displayColor: colors.primaryText);
  }
}
