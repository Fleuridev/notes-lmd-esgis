import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/theme/app_colors.dart';
import 'package:notes_lmd_esgis/theme/app_theme.dart';

double _luminance(Color c) {
  double canal(double v) =>
      v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
}

double contraste(Color a, Color b) {
  final (la, lb) = (_luminance(a), _luminance(b));
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  for (final luminosite in Brightness.values) {
    group('thème ${luminosite.name}', () {
      final theme = construireTheme(luminosite);
      final s = theme.colorScheme;
      final c = theme.extension<AppColors>()!;

      final paires = <String, (Color, Color)>{
        'texte sur carte': (s.onSurface, s.surface),
        'texte sur fond': (s.onSurface, c.background),
        'secondaire sur carte': (s.onSurfaceVariant, s.surface),
        'secondaire sur fond': (s.onSurfaceVariant, c.background),
        'secondaire sur surfaceContainer': (
          s.onSurfaceVariant,
          s.surfaceContainer,
        ),
        'bouton principal or': (s.onPrimary, s.primary),
        'en-tête rouge': (c.onMarque, c.marque),
        'pilule blanche de l\'en-tête': (c.onAccent, c.onMarque),
        'cellule active': (s.onSurface, c.fondChampActif),
        'note dans une cellule': (s.onSurface, c.inputFill),
        'V': (c.vText, c.vBg),
        'NV': (c.nvText, c.nvBg),
        'À compléter': (c.incText, c.incBg),
        'En attente': (c.attText, c.attBg),
        'moyenne < 7 sur carte': (c.nvText, s.surface),
      };

      for (final MapEntry(key: nom, value: (texte, fond)) in paires.entries) {
        test('$nom ≥ 4,5:1', () {
          expect(contraste(texte, fond), greaterThanOrEqualTo(4.5));
        });
      }

      test('l\'orange des NV se distingue du rouge de marque', () {
        expect(c.nvText, isNot(c.marque));
      });
    });
  }
}
