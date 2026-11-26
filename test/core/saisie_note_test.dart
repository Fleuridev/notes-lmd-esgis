import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/core/saisie_note.dart';

import '../helpers.dart';

void main() {
  group('analyserSaisieNote', () {
    void valide(String texte, String attendu) {
      final r = analyserSaisieNote(texte);
      expect(r, isA<SaisieValide>(), reason: texte);
      expect((r as SaisieValide).valeur, d(attendu), reason: texte);
    }

    void invalide(String texte, String extrait) {
      final r = analyserSaisieNote(texte);
      expect(r, isA<SaisieInvalide>(), reason: texte);
      expect((r as SaisieInvalide).message, contains(extrait), reason: texte);
    }

    test('vide → SaisieVide', () {
      expect(analyserSaisieNote(''), isA<SaisieVide>());
      expect(analyserSaisieNote('   '), isA<SaisieVide>());
    });

    test('virgule et point acceptés', () {
      valide('12,5', '12.5');
      valide('12.5', '12.5');
      valide(' 8,25 ', '8.25');
      valide('15', '15');
    });

    test('séparateur final toléré pendant la frappe', () {
      valide('12,', '12');
    });

    test('bornes 0 et 20 incluses', () {
      valide('0', '0');
      valide('20', '20');
      valide('20,00', '20');
    });

    test('hors bornes refusé', () {
      invalide('20,01', 'entre 0 et 20');
      invalide('21', 'entre 0 et 20');
    });

    test('plus de 2 décimales refusé', () {
      invalide('12,345', '2 décimales');
    });

    test('formats invalides refusés', () {
      for (final t in ['-1', 'abc', ',5', '12,5,3', '1 2', '12;5']) {
        invalide(t, 'Format invalide');
      }
    });
  });

  test('formaterNote', () {
    expect(formaterNote(d('12.5')), '12,50');
    expect(formaterNote(d('6')), '6,00');
  });
}
