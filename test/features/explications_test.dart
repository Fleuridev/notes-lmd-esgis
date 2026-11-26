import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/core/annee_universitaire.dart';
import 'package:notes_lmd_esgis/domain/engine/moteur_calcul.dart';
import 'package:notes_lmd_esgis/domain/engine/regles_calcul.dart';
import 'package:notes_lmd_esgis/domain/models/maquette.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/resultats.dart';
import 'package:notes_lmd_esgis/features/detail_ue/explications.dart';

import '../helpers.dart';

void main() {
  final moteur = MoteurCalcul();
  final regles = ReglesCalcul();
  final ue = Ue(
    id: 'algo',
    intitule: 'Algorithmique et structures de données',
    ecus: const [
      Ecu(id: 'base', intitule: 'Algorithmique de base', coefficient: 3),
      Ecu(id: 'sd', intitule: 'Structures de données', coefficient: 3),
    ],
  );

  ResultatUe resultat(List<String> moyennes) =>
      moteur.calculerUe(ue, notesPourMoyennes(ue, moyennes));

  group('expliquerUe', () {
    test('NV éliminatoire : phrase type de la spec', () {
      expect(
        expliquerUe(resultat(['15,80', '6,60']), regles),
        'Votre moyenne atteint 11,20, au-dessus de 10. Mais l\'ECU Structures '
        'de données a 6,60 : c\'est sous la note éliminatoire de 7. Une seule '
        'note sous 7 suffit pour que l\'UE ne soit pas validée.',
      );
    });

    test('NV moyenne : indique ce qu\'il manque', () {
      expect(
        expliquerUe(resultat(['9,00', '8,80']), regles),
        'Aucun ECU n\'est sous 7, mais la moyenne de l\'UE (8,90) n\'atteint '
        'pas 10. Il manque 1,10 point de moyenne.',
      );
    });

    test('NV pour les deux causes, plusieurs ECU bloquants', () {
      final phrase = expliquerUe(resultat(['6,00', '5,00']), regles);
      expect(phrase, contains('(5,50) n\'atteint pas 10'));
      expect(
        phrase,
        contains(
          'Algorithmique de base (6,00) et Structures de données (5,00)',
        ),
      );
    });

    test('V : crédits définitivement acquis', () {
      expect(
        expliquerUe(resultat(['8,20', '14,80']), regles),
        'Moyenne de 11,50 et aucun ECU sous 7 : les deux conditions sont '
        'remplies. L\'UE vous rapporte ses 6 crédits, définitivement acquis.',
      );
    });

    test('incomplète, avec ECU déjà éliminatoire', () {
      final r = moteur.calculerUe(ue, {
        'sd': NoteEcu(ecuId: 'sd', cc: s('5'), et: s('5')),
      });
      final phrase = expliquerUe(r, regles);
      expect(phrase, startsWith('Notes manquantes pour 1 ECU sur 2'));
      expect(phrase, contains('ne pourra donc pas être validée'));
    });
  });

  test('conditionsValidation : une remplie, l\'autre non', () {
    final c = conditionsValidation(resultat(['15,80', '6,60']), regles);
    expect(c[0].libelle, 'Moyenne de l\'UE au moins 10');
    expect(c[0].remplie, isTrue);
    expect(c[0].detail, isNull);
    expect(c[1].libelle, 'Aucun ECU sous 7');
    expect(c[1].remplie, isFalse);
    expect(c[1].detail, 'Structures de données : 6,60');
    expect(
      conditionsValidation(moteur.calculerUe(ue, const {}), regles),
      isEmpty,
    );
  });

  test('causesCourtes', () {
    expect(causesCourtes(resultat(['15,80', '6,60']), regles), [
      'Structures de données : 6,60 < 7 (note éliminatoire)',
    ]);
    expect(causesCourtes(resultat(['9,00', '8,80']), regles), [
      'Moyenne 8,90 < 10 (moyenne insuffisante)',
    ]);
    expect(causesCourtes(resultat(['12', '14']), regles), isEmpty);
  });

  test('ligneIncompletude', () {
    expect(
      ligneIncompletude(moteur.calculerUe(ue, const {})),
      'Aucune note saisie',
    );
    expect(
      ligneIncompletude(
        moteur.calculerUe(ue, {
          'base': NoteEcu(ecuId: 'base', cc: s('12'), et: s('12')),
        }),
      ),
      '1 ECU sur 2 à compléter',
    );
    expect(ligneIncompletude(resultat(['12', '14'])), isNull);
  });

  test('semantiqueUe : libellé complet de la spec', () {
    expect(
      semantiqueUe(resultat(['15,80', '6,60']), regles),
      'Algorithmique et structures de données, 6 crédits, moyenne 11,20, non '
      'validée. Structures de données : 6,60 inférieur à 7, note éliminatoire.',
    );
  });

  test('libelleCredits accorde au singulier', () {
    expect(libelleCredits(0), '0 crédit');
    expect(libelleCredits(1), '1 crédit');
    expect(libelleCredits(6), '6 crédits');
  });

  test('formaterSeuil', () {
    expect(formaterSeuil(d('10')), '10');
    expect(formaterSeuil(d('9,5')), '9,50');
  });

  test('années universitaires', () {
    expect(anneeUniversitaireCourante(DateTime(2026, 10, 30)), '2026-2027');
    expect(anneeUniversitaireCourante(DateTime(2026, 9)), '2026-2027');
    expect(anneeUniversitaireCourante(DateTime(2026, 8, 31)), '2025-2026');
    expect(anneesUniversitairesProposees(DateTime(2026, 11, 3)), [
      '2025-2026',
      '2026-2027',
      '2027-2028',
    ]);
  });
}
