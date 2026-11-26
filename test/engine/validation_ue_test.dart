import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/domain/engine/moteur_calcul.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/resultats.dart';

import '../helpers.dart';

const _moy = CauseNonValidation.moyenneInsuffisante;
const _elim = CauseNonValidation.noteEliminatoire;

void main() {
  final moteur = MoteurCalcul();

  // Cas du PV : (moyennes ECU, coefficients, moyenne UE, statut, causes).
  final cas =
      <(List<String>, List<int>?, String, StatutUe, Set<CauseNonValidation>)>[
        (
          ['0,80', '10,20', '5,40'],
          null,
          '5,47',
          StatutUe.nonValidee,
          {_moy, _elim},
        ),
        (['16,80', '6,80'], null, '11,80', StatutUe.nonValidee, {_elim}),
        (['8,20', '14,80'], [3, 3], '11,50', StatutUe.validee, {}),
        (['6,60', '15,80'], [3, 3], '11,20', StatutUe.nonValidee, {_elim}),
        (['7,00', '9,80', '16,50'], null, '11,10', StatutUe.validee, {}),
        (['15,50', '7,20'], null, '11,35', StatutUe.validee, {}),
        (['13,60', '10,40', '9,70'], null, '11,23', StatutUe.validee, {}),
        (
          ['14,00', '10,30', '6,00'],
          null,
          '10,10',
          StatutUe.nonValidee,
          {_elim},
        ),
        (['16,40', '15,65'], null, '16,03', StatutUe.validee, {}),
        (['10,40', '12,29'], null, '11,35', StatutUe.validee, {}),
      ];

  group('Validation UE (PV)', () {
    for (final (moyennes, coefs, moyUe, statut, causes) in cas) {
      test('$moyennes → $moyUe ${statut.name}', () {
        final ue = ueDeTest(moyennes.length, coefs: coefs);
        final r = moteur.calculerUe(ue, notesPourMoyennes(ue, moyennes));

        expect(r.moyenne, d(moyUe));
        expect(r.statut, statut);
        expect(r.causes, causes);
        expect(r.creditsAcquis, statut == StatutUe.validee ? ue.credits : 0);
      });
    }

    test('[8,20 ; 14,80] coef 3/3 rapporte 6 crédits', () {
      final ue = ueDeTest(2, coefs: [3, 3]);
      final r = moteur.calculerUe(ue, notesPourMoyennes(ue, ['8,20', '14,80']));
      expect(r.creditsAcquis, 6);
    });

    test('ECU bloquants listés : [0,80 ; 10,20 ; 5,40]', () {
      final ue = ueDeTest(3);
      final r = moteur.calculerUe(
        ue,
        notesPourMoyennes(ue, ['0,80', '10,20', '5,40']),
      );
      expect(r.ecusBloquants.map((e) => e.ecu.id), [
        ue.ecus[0].id,
        ue.ecus[2].id,
      ]);
    });

    test('moyenne seule insuffisante, sans note éliminatoire', () {
      final ue = ueDeTest(2);
      final r = moteur.calculerUe(ue, notesPourMoyennes(ue, ['9,00', '9,99']));
      expect(r.statut, StatutUe.nonValidee);
      expect(r.causes, {_moy});
      expect(r.ecusBloquants, isEmpty);
    });

    test('moyenne exactement au seuil 10,00 → V', () {
      final ue = ueDeTest(2);
      final r = moteur.calculerUe(ue, notesPourMoyennes(ue, ['8,00', '12,00']));
      expect(r.moyenne, d('10'));
      expect(r.statut, StatutUe.validee);
    });

    test('coefficients inégaux pondèrent la moyenne', () {
      final ue = ueDeTest(2, coefs: [3, 2]);
      // (10 × 3 + 15 × 2) / 5 = 12
      final r = moteur.calculerUe(ue, notesPourMoyennes(ue, ['10', '15']));
      expect(r.moyenne, d('12'));
      expect(r.creditsAcquis, 5);
    });
  });

  group('Arrondi en cascade', () {
    test('CC 12,73 / ET 12 → ECU 12,29 ; UE [10,40 ; 12,29] → 11,35', () {
      final ue = ueDeTest(2);
      final r = moteur.calculerUe(ue, {
        ue.ecus[0].id: NoteEcu(
          ecuId: ue.ecus[0].id,
          cc: s('10,40'),
          et: s('10,40'),
        ),
        ue.ecus[1].id: NoteEcu(
          ecuId: ue.ecus[1].id,
          cc: s('12,73'),
          et: s('12'),
        ),
      });
      expect(r.resultatsEcu[1].moyenne, d('12,29'));
      expect(r.moyenne, d('11,35'));
    });

    test('l\'UE utilise les moyennes ECU arrondies, pas les brutes', () {
      // ECU 2 brut : 0,4 × 10 + 0,6 × 10,01 = 10,006 → 10,01.
      // Cascade : (10 + 10,01) / 2 = 10,005 → 10,01.
      // Sans cascade on obtiendrait (10 + 10,006) / 2 = 10,003 → 10,00.
      final ue = ueDeTest(2);
      final r = moteur.calculerUe(ue, {
        ue.ecus[0].id: NoteEcu(ecuId: ue.ecus[0].id, cc: s('10'), et: s('10')),
        ue.ecus[1].id: NoteEcu(
          ecuId: ue.ecus[1].id,
          cc: s('10'),
          et: s('10,01'),
        ),
      });
      expect(r.moyenne, d('10,01'));
    });
  });

  group('UE incomplète', () {
    test('un ECU sans note → incomplète, pas de moyenne, 0 crédit', () {
      final ue = ueDeTest(2);
      final notes = {
        ue.ecus[0].id: NoteEcu(ecuId: ue.ecus[0].id, cc: s('15'), et: s('15')),
      };
      final r = moteur.calculerUe(ue, notes);
      expect(r.statut, StatutUe.incomplete);
      expect(r.moyenne, isNull);
      expect(r.causes, isEmpty);
      expect(r.creditsAcquis, 0);
      expect(r.resultatsEcu[1].statut, StatutEcu.nonSaisi);
    });

    test('ECU complet éliminatoire signalé même si l\'UE est incomplète', () {
      final ue = ueDeTest(2);
      final notes = {
        ue.ecus[0].id: NoteEcu(ecuId: ue.ecus[0].id, cc: s('5'), et: s('5')),
      };
      final r = moteur.calculerUe(ue, notes);
      expect(r.statut, StatutUe.incomplete);
      expect(r.ecusBloquants.single.ecu.id, ue.ecus[0].id);
    });

    test('ECU partiel (CC 15 seul) → UE incomplète, aucune alerte', () {
      final ue = ueDeTest(1);
      final notes = {ue.ecus[0].id: NoteEcu(ecuId: ue.ecus[0].id, cc: s('15'))};
      final r = moteur.calculerUe(ue, notes);
      expect(r.statut, StatutUe.incomplete);
      expect(r.resultatsEcu.single.statut, StatutEcu.enAttente);
      expect(r.moyenne, isNull);
      expect(r.ecusBloquants, isEmpty);
    });

    test('CC 15 + ET absent → UE NV pour note éliminatoire', () {
      final ue = ueDeTest(1);
      final notes = {
        ue.ecus[0].id: NoteEcu(
          ecuId: ue.ecus[0].id,
          cc: s('15'),
          et: const Note.absent(),
        ),
      };
      final r = moteur.calculerUe(ue, notes);
      expect(r.statut, StatutUe.nonValidee);
      expect(r.moyenne, d('6'));
      expect(r.causes, {_moy, _elim});
    });
  });
}
