import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/data/maquettes/maquette_parser.dart';
import 'package:notes_lmd_esgis/domain/engine/moteur_calcul.dart';
import 'package:notes_lmd_esgis/domain/models/maquette.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/resultats.dart';

import '../helpers.dart';

void main() {
  final moteur = MoteurCalcul();
  final s1 = parserMaquette(
    File('assets/maquettes/l1_irt.json').readAsStringSync(),
  ).semestre(1);

  /// Gives every ECU of each UE of [s1] the same average, so the UE average
  /// equals that value exactly.
  Map<String, NoteEcu> notesParUe(Map<String, String> moyenneParUe) => {
    for (final ue in s1.ues)
      ...notesPourMoyennes(ue, [for (final _ in ue.ecus) moyenneParUe[ue.id]!]),
  };

  group('Semestre complet (PV)', () {
    test(
      'toutes UE V (12,53 / 16,03 / 14,90 / 16,00 / 15,57 / 16,09) → 30/30',
      () {
        final r = moteur.calculerSemestre(
          s1,
          notesParUe({
            's1_analyse': '12,53',
            's1_algebre': '16,03',
            's1_algo': '14,90',
            's1_langages': '16,00',
            's1_electronique': '15,57',
            's1_langue': '16,09',
          }),
        );

        expect(
          r.resultatsUe.every((u) => u.statut == StatutUe.validee),
          isTrue,
        );
        expect(r.creditsAcquis, 30);
        expect(r.creditsTotal, 30);
        expect(r.estComplet, isTrue);
        // (12,53×6 + 16,03×4 + 14,90×6 + 16,00×4 + 15,57×6 + 16,09×4) / 30
        // = 450,48 / 30 = 15,016 → 15,02
        expect(r.moyenneIndicative, d('15,02'));
      },
    );

    test('Langages V + Électronique V, autres NV → 10/30', () {
      final r = moteur.calculerSemestre(
        s1,
        notesParUe({
          's1_analyse': '8,00',
          's1_algebre': '9,50',
          's1_algo': '6,00',
          's1_langages': '12,00',
          's1_electronique': '11,00',
          's1_langue': '9,99',
        }),
      );

      expect(r.creditsAcquis, 10);
      expect(r.resultatsUe.where((u) => u.estValidee).map((u) => u.ue.id), [
        's1_langages',
        's1_electronique',
      ]);
    });

    test('pas de compensation : une UE à 20 ne sauve pas une UE à 9', () {
      final r = moteur.calculerSemestre(
        s1,
        notesParUe({
          's1_analyse': '20',
          's1_algebre': '9',
          's1_algo': '20',
          's1_langages': '20',
          's1_electronique': '20',
          's1_langue': '20',
        }),
      );
      expect(r.creditsAcquis, 26);
      expect(r.moyenneIndicative! >= d('10'), isTrue);
    });
  });

  group('Semestre incomplet', () {
    test('sans aucune note : 0/30, pas de moyenne indicative', () {
      final r = moteur.calculerSemestre(s1, const {});
      expect(r.creditsAcquis, 0);
      expect(r.estComplet, isFalse);
      expect(r.moyenneIndicative, isNull);
      expect(
        r.resultatsUe.every((u) => u.statut == StatutUe.incomplete),
        isTrue,
      );
    });

    test('crédits des UE complètes et validées comptés même si incomplet', () {
      final langages = s1.ues.firstWhere((u) => u.id == 's1_langages');
      final r = moteur.calculerSemestre(
        s1,
        notesPourMoyennes(langages, ['14', '14']),
      );
      expect(r.creditsAcquis, 4);
      expect(r.moyenneIndicative, isNull);
    });
  });

  test('semestre sans UE : erreur de somme des coefficients', () {
    expect(
      () => moteur.calculerSemestre(Semestre(numero: 9, ues: []), const {}),
      throwsStateError,
    );
  });
}
