import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/core/arrondi.dart';
import 'package:rational/rational.dart';

import '../helpers.dart';

void main() {
  group('arrondirDemiSuperieur', () {
    test('16,025 → 16,03 (demi supérieur)', () {
      expect(arrondirDemiSuperieur(Rational.parse('16.025'), 2), d('16,03'));
    });

    test('16,0249 → 16,02', () {
      expect(arrondirDemiSuperieur(Rational.parse('16.0249'), 2), d('16,02'));
    });

    test('fraction infinie : 16,4 / 3 → 5,47', () {
      expect(arrondirDemiSuperieur(d('16,4') / d('3'), 2), d('5,47'));
    });

    test('valeur déjà exacte inchangée', () {
      expect(arrondirDemiSuperieur(Rational.parse('11.5'), 2), d('11,50'));
    });

    test('0 décimale', () {
      expect(arrondirDemiSuperieur(Rational.parse('9.5'), 0), d('10'));
    });
  });
}
