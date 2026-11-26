import 'package:flutter/material.dart';

import '../domain/models/resultats.dart';

/// Foreground/background pair; every pair meets WCAG AA (≥ 4.5:1).
@immutable
final class PaireCouleurs {
  const PaireCouleurs(this.texte, this.fond);
  final Color texte;
  final Color fond;
}

/// Tokens de la direction B « Marque » absents de [ColorScheme].
///
/// Red is the brand and stays in the header. Actions are gold, so the main
/// button never looks like an alert, and NV is a burnt orange of its own.
@immutable
final class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.marque,
    required this.onMarque,
    required this.selection,
    required this.accent,
    required this.onAccent,
    required this.bordureChamp,
    required this.fondChampActif,
    required this.inputFill,
    required this.vText,
    required this.vBg,
    required this.nvText,
    required this.nvBg,
    required this.incText,
    required this.incBg,
    required this.attText,
    required this.attBg,
  });

  final Color background;

  /// Rouge de l'en-tête et des barres d'app.
  final Color marque;
  final Color onMarque;

  /// Élément choisi : cellule active, carte sélectionnée, bouton radio.
  final Color selection;
  final Color accent;
  final Color onAccent;
  final Color bordureChamp;
  final Color fondChampActif;
  final Color inputFill;
  final Color vText;
  final Color vBg;
  final Color nvText;
  final Color nvBg;
  final Color incText;
  final Color incBg;
  final Color attText;
  final Color attBg;

  static const light = AppColors(
    background: Color(0xFFF4F4F4),
    marque: Color(0xFFA61C2B),
    onMarque: Color(0xFFFFFFFF),
    selection: Color(0xFF1A1A1A),
    accent: Color(0xFFF4BE3E),
    onAccent: Color(0xFF1A1A1A),
    bordureChamp: Color(0xFFC4C4C4),
    fondChampActif: Color(0xFFFFF4D6),
    inputFill: Color(0xFFFFFFFF),
    vText: Color(0xFF14532D),
    vBg: Color(0xFFE6F4EA),
    nvText: Color(0xFFA33A0A),
    nvBg: Color(0xFFFFEDE5),
    incText: Color(0xFF404040),
    incBg: Color(0xFFEDEDED),
    attText: Color(0xFF6D4C00),
    attBg: Color(0xFFFFF4D6),
  );

  static const dark = AppColors(
    background: Color(0xFF121212),
    marque: Color(0xFF7E1520),
    onMarque: Color(0xFFFFFFFF),
    selection: Color(0xFFF2F2F2),
    accent: Color(0xFFF4BE3E),
    onAccent: Color(0xFF1A1A1A),
    bordureChamp: Color(0xFF5A5A5A),
    fondChampActif: Color(0xFF3A2F12),
    inputFill: Color(0xFF171717),
    vText: Color(0xFF8FD19E),
    vBg: Color(0xFF16301C),
    nvText: Color(0xFFFFB59A),
    nvBg: Color(0xFF3D1E12),
    incText: Color(0xFFC9CDD4),
    incBg: Color(0xFF2A3039),
    attText: Color(0xFFF5C878),
    attBg: Color(0xFF33280F),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;

  PaireCouleurs get validee => PaireCouleurs(vText, vBg);
  PaireCouleurs get nonValidee => PaireCouleurs(nvText, nvBg);
  PaireCouleurs get incomplete => PaireCouleurs(incText, incBg);
  PaireCouleurs get enAttente => PaireCouleurs(attText, attBg);

  PaireCouleurs pour(StatutUe statut) => switch (statut) {
    StatutUe.validee => validee,
    StatutUe.nonValidee => nonValidee,
    StatutUe.incomplete => incomplete,
  };

  @override
  AppColors copyWith({
    Color? background,
    Color? marque,
    Color? onMarque,
    Color? selection,
    Color? accent,
    Color? onAccent,
    Color? bordureChamp,
    Color? fondChampActif,
    Color? inputFill,
    Color? vText,
    Color? vBg,
    Color? nvText,
    Color? nvBg,
    Color? incText,
    Color? incBg,
    Color? attText,
    Color? attBg,
  }) => AppColors(
    background: background ?? this.background,
    marque: marque ?? this.marque,
    onMarque: onMarque ?? this.onMarque,
    selection: selection ?? this.selection,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    bordureChamp: bordureChamp ?? this.bordureChamp,
    fondChampActif: fondChampActif ?? this.fondChampActif,
    inputFill: inputFill ?? this.inputFill,
    vText: vText ?? this.vText,
    vBg: vBg ?? this.vBg,
    nvText: nvText ?? this.nvText,
    nvBg: nvBg ?? this.nvBg,
    incText: incText ?? this.incText,
    incBg: incBg ?? this.incBg,
    attText: attText ?? this.attText,
    attBg: attBg ?? this.attBg,
  );

  @override
  AppColors lerp(AppColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}
