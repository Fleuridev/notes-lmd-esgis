import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/domain/engine/moteur_calcul.dart';
import 'package:notes_lmd_esgis/domain/engine/regles_calcul.dart';
import 'package:notes_lmd_esgis/domain/models/maquette.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/resultats.dart';
import 'package:notes_lmd_esgis/domain/policies/rattrapage_policy.dart';

import '../helpers.dart';

/// Test double: always keeps the rattrapage note when present.
final class _RattrapageRemplace implements RattrapagePolicy {
  @override
  Decimal moyenneRetenue(Decimal moyenneInitiale, NoteEcu note) =>
      note.noteRattrapage ?? moyenneInitiale;
}

void main() {
  const ecu = Ecu(id: 'ecu', intitule: 'ECU', coefficient: 2);

  group('ReglesCalcul', () {
    test('valeurs par défaut du PV', () {
      final r = ReglesCalcul();
      expect(r.poidsCC, d('0,4'));
      expect(r.poidsET, d('0,6'));
      expect(r.seuilValidationUE, d('10'));
      expect(r.noteEliminatoireECU, d('7'));
      expect(r.decimales, 2);
    });

    test('refuse des poids dont la somme ≠ 1', () {
      expect(
        () => ReglesCalcul(poidsCC: d('0,5'), poidsET: d('0,6')),
        throwsArgumentError,
      );
    });

    test('refuse un nombre de décimales négatif', () {
      expect(() => ReglesCalcul(decimales: -1), throwsArgumentError);
    });

    test('règles personnalisées appliquées par le moteur', () {
      final moteur = MoteurCalcul(
        regles: ReglesCalcul(
          poidsCC: d('0,5'),
          poidsET: d('0,5'),
          seuilValidationUE: d('12'),
          noteEliminatoireECU: d('5'),
        ),
      );
      final ue = ueDeTest(2);
      // ECU 1 : (6 + 6) / 2 = 6 → non éliminatoire avec seuil 5.
      final notes = {
        ue.ecus[0].id: NoteEcu(ecuId: ue.ecus[0].id, cc: s('6'), et: s('6')),
        ue.ecus[1].id: NoteEcu(ecuId: ue.ecus[1].id, cc: s('20'), et: s('16')),
      };
      final r = moteur.calculerUe(ue, notes);
      expect(r.moyenne, d('12'));
      expect(r.statut, StatutUe.validee);
    });
  });

  group('RattrapagePolicy', () {
    test('AucunRattrapage ignore la note de rattrapage', () {
      final r = MoteurCalcul().calculerEcu(
        ecu,
        NoteEcu(ecuId: 'ecu', cc: s('5'), et: s('5'), noteRattrapage: d('15')),
      );
      expect(r.moyenne, d('5'));
      expect(r.estEliminatoire, isTrue);
    });

    test('une autre politique peut être injectée', () {
      final r = MoteurCalcul(rattrapage: _RattrapageRemplace()).calculerEcu(
        ecu,
        NoteEcu(ecuId: 'ecu', cc: s('5'), et: s('5'), noteRattrapage: d('15')),
      );
      expect(r.moyenne, d('15'));
      expect(r.estEliminatoire, isFalse);
    });
  });
}
