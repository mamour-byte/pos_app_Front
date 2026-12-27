/// Tokens de mise en page partagés par toute l'application.
///
/// Ils ne contiennent intentionnellement aucune couleur : la palette reste
/// définie uniquement dans `AppColors`.
abstract final class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

abstract final class AppMotion {
  static const Duration short = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration long = Duration(milliseconds: 600);
}

/// Tailles minimales recommandées pour les cibles tactiles (Material 3).
abstract final class AppTapTarget {
  static const double standard = 44;
  static const double comfortable = 48;
}
