/// Espacements.
abstract final class AppSpacing {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;

  static const double margeMobile = s16;
  static const double margeWeb = s32;
}

/// Rayons.
abstract final class AppRadius {
  static const double badge = 8;
  static const double cellule = 10;
  static const double bouton = 14;
  static const double plaqueLogo = 8;
  static const double bandeau = 14;
  static const double carte = 16;
  static const double carteResume = 20;
  static const double enTete = 24;
  static const double bottomSheet = 28;
}

/// Tailles fixes.
abstract final class AppSizes {
  static const double cibleTactile = 48;
  static const double bouton = 52;
  static const double barreApp = 64;
  static const double celluleNote = 48;

  /// Largeur à partir de laquelle la mise en page web s'applique.
  static const double grandEcran = 1024;
  static const double contenuMax = 1400;

  static const double logoMobile = 20;
  static const double logoWeb = 24;
  static const double logoGrand = 28;
}
