import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';

const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFFF4BE3E),
  onPrimary: Color(0xFF1A1A1A),
  secondary: Color(0xFFF4BE3E),
  onSecondary: Color(0xFF1A1A1A),
  error: Color(0xFFA33A0A),
  onError: Color(0xFFFFFFFF),
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF1A1A1A),
  onSurfaceVariant: Color(0xFF595959),
  surfaceContainer: Color(0xFFEDEDED),
  outline: Color(0xFFC4C4C4),
  outlineVariant: Color(0xFFEEEEEE),
);

const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFF4BE3E),
  onPrimary: Color(0xFF1A1A1A),
  secondary: Color(0xFFF4BE3E),
  onSecondary: Color(0xFF1A1A1A),
  error: Color(0xFFFFB59A),
  onError: Color(0xFF3D1E12),
  surface: Color(0xFF1E1E1E),
  onSurface: Color(0xFFF2F2F2),
  onSurfaceVariant: Color(0xFFB3B3B3),
  surfaceContainer: Color(0xFF2A2A2A),
  outline: Color(0xFF5A5A5A),
  outlineVariant: Color(0xFF2C2C2C),
);

const _police = 'Manrope';

TextStyle _style(double taille, double interligne, FontWeight graisse) =>
    TextStyle(
      fontFamily: _police,
      fontSize: taille,
      height: interligne / taille,
      fontWeight: graisse,
      letterSpacing: 0,
    );

/// Rien sous 14 sp.
TextTheme _typographie(Color couleur) => TextTheme(
  displayLarge: _style(36, 40, FontWeight.w800),
  displayMedium: _style(36, 40, FontWeight.w800),
  displaySmall: _style(30, 36, FontWeight.w800),
  headlineLarge: _style(30, 36, FontWeight.w800),
  headlineMedium: _style(26, 32, FontWeight.w800),
  headlineSmall: _style(22, 28, FontWeight.w800),
  titleLarge: _style(18, 24, FontWeight.w700),
  titleMedium: _style(16, 22, FontWeight.w700),
  titleSmall: _style(15, 21, FontWeight.w700),
  bodyLarge: _style(15, 22, FontWeight.w400),
  bodyMedium: _style(14, 20, FontWeight.w400),
  bodySmall: _style(14, 20, FontWeight.w400),
  labelLarge: _style(15, 22, FontWeight.w600),
  labelMedium: _style(14, 20, FontWeight.w600),
  labelSmall: _style(14, 20, FontWeight.w600),
).apply(bodyColor: couleur, displayColor: couleur);

ThemeData construireTheme(Brightness luminosite) {
  final clair = luminosite == Brightness.light;
  final schema = clair ? _lightScheme : _darkScheme;
  final couleurs = clair ? AppColors.light : AppColors.dark;
  final texte = _typographie(schema.onSurface);

  OutlineInputBorder bordure(Color couleur, double epaisseur) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.cellule),
        borderSide: BorderSide(color: couleur, width: epaisseur),
      );

  return ThemeData(
    brightness: luminosite,
    colorScheme: schema,
    fontFamily: _police,
    textTheme: texte,
    scaffoldBackgroundColor: couleurs.background,
    dividerColor: schema.outlineVariant,
    extensions: [couleurs],
    appBarTheme: AppBarTheme(
      backgroundColor: couleurs.marque,
      foregroundColor: couleurs.onMarque,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: AppSizes.barreApp,
      titleTextStyle: texte.titleLarge?.copyWith(color: couleurs.onMarque),
      iconTheme: IconThemeData(color: couleurs.onMarque),
      actionsIconTheme: IconThemeData(color: couleurs.onMarque),
    ),
    // Cards stand out from the grey page by their fill alone, without borders.
    cardTheme: CardThemeData(
      color: schema.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.carte),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: couleurs.accent,
        foregroundColor: couleurs.onAccent,
        minimumSize: const Size(AppSizes.cibleTactile, AppSizes.bouton),
        textStyle: texte.titleMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.bouton),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: schema.surface,
        foregroundColor: schema.onSurface,
        minimumSize: const Size(AppSizes.cibleTactile, AppSizes.bouton),
        side: BorderSide(color: schema.onSurface, width: 1.5),
        textStyle: texte.titleSmall,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.bouton),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: schema.onSurface,
        minimumSize: const Size(AppSizes.cibleTactile, AppSizes.cibleTactile),
        textStyle: texte.titleSmall,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(AppSizes.cibleTactile, AppSizes.cibleTactile),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: couleurs.inputFill,
      hintStyle: texte.bodyLarge?.copyWith(color: schema.onSurfaceVariant),
      errorStyle: texte.bodyMedium?.copyWith(color: couleurs.nvText),
      border: bordure(couleurs.bordureChamp, 1.5),
      enabledBorder: bordure(couleurs.bordureChamp, 1.5),
      disabledBorder: bordure(couleurs.bordureChamp, 1.5),
      focusedBorder: bordure(couleurs.selection, 2),
      errorBorder: bordure(couleurs.nvText, 2),
      focusedErrorBorder: bordure(couleurs.nvText, 2),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (etats) => etats.contains(WidgetState.selected)
            ? couleurs.selection
            : schema.onSurfaceVariant,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: couleurs.selection,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: schema.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.bottomSheet),
        ),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: couleurs.selection),
  );
}
