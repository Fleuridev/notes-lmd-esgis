import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Semestre affiché, partagé par le tableau de bord et la saisie.
class SemestreSelectionne extends Notifier<int> {
  @override
  int build() => 1;

  void choisir(int numero) => state = numero;
}

final semestreSelectionneProvider = NotifierProvider<SemestreSelectionne, int>(
  SemestreSelectionne.new,
);

enum Onglet { semestre, comprendre }

class OngletActif extends Notifier<Onglet> {
  @override
  Onglet build() => Onglet.semestre;

  void choisir(Onglet onglet) => state = onglet;
}

final ongletActifProvider = NotifierProvider<OngletActif, Onglet>(
  OngletActif.new,
);

/// Choix clair/sombre du grand écran, gardé en mémoire uniquement. Sur
/// téléphone, le thème suit le système.
class ModeTheme extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void choisir(ThemeMode mode) => state = mode;
}

final modeThemeProvider = NotifierProvider<ModeTheme, ThemeMode>(ModeTheme.new);
