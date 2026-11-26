import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/data/maquettes/maquette_loader.dart';
import 'package:notes_lmd_esgis/data/maquettes/maquette_parser.dart';

import '../helpers.dart';

Map<String, Object?> _maquetteMinimale({
  int coefficient = 30,
  int credits = 30,
  String idEcu = 'e1',
}) => {
  'id': 'm',
  'niveau': 'L1',
  'filiere': 'Test',
  'sigle': 'T',
  'semestres': [
    {
      'numero': 1,
      'ues': [
        {
          'id': 'u1',
          'intitule': 'UE',
          'credits': credits,
          'ecus': [
            {'id': idEcu, 'intitule': 'ECU', 'coefficient': coefficient},
          ],
        },
      ],
    },
  ],
};

Matcher _invalide(String extrait) => throwsA(
  isA<MaquetteInvalideException>().having(
    (e) => e.message,
    'message',
    contains(extrait),
  ),
);

void main() {
  group('Maquette L1 IRT réelle', () {
    final maquette = parserMaquette(
      File('assets/maquettes/l1_irt.json').readAsStringSync(),
    );

    test('deux semestres de 30 crédits', () {
      expect(maquette.libelle, 'L1 IRT');
      expect(maquette.semestres.map((s) => s.credits), [30, 30]);
    });

    test('S1 : 6 UE, S2 : 7 UE à confirmer', () {
      expect(maquette.semestre(1).ues, hasLength(6));
      expect(maquette.semestre(1).aConfirmer, isFalse);
      expect(maquette.semestre(2).ues, hasLength(7));
      expect(maquette.semestre(2).aConfirmer, isTrue);
    });

    test('crédits des UE conformes à la maquette', () {
      expect(maquette.semestre(1).ues.map((u) => u.credits), [
        6,
        4,
        6,
        4,
        6,
        4,
      ]);
      expect(maquette.semestre(2).ues.map((u) => u.credits), [
        6,
        4,
        5,
        4,
        4,
        4,
        3,
      ]);
    });

    test('chargerMaquette lit l\'asset via le bundle', () async {
      final m = await chargerMaquette('l1_irt', bundle: FichierBundle());
      expect(m.id, 'l1_irt');
      expect(m.semestre(2).libelle, 'S2');
    });

    test('chargerMaquette refuse une maquette inconnue', () {
      expect(chargerMaquette('l2_xyz'), _invalide('inconnue'));
    });
  });

  group('Validation au chargement', () {
    String json(Map<String, Object?> m) => jsonEncode(m);

    test('maquette minimale valide', () {
      expect(parserMaquette(json(_maquetteMinimale())).semestres, hasLength(1));
    });

    test('semestre ≠ 30 crédits refusé', () {
      expect(
        () => parserMaquette(
          json(_maquetteMinimale(coefficient: 28, credits: 28)),
        ),
        _invalide('totalise 28 crédits'),
      );
    });

    test('crédits UE ≠ somme des coefficients refusé', () {
      expect(
        () => parserMaquette(json(_maquetteMinimale(credits: 29))),
        _invalide('déclare 29 crédits'),
      );
    });

    test('coefficient nul refusé', () {
      expect(
        () => parserMaquette(
          json(_maquetteMinimale(coefficient: 0, credits: 0)),
          creditsAttendus: 0,
        ),
        _invalide('coefficient 0'),
      );
    });

    test('identifiant en double refusé', () {
      expect(
        () => parserMaquette(json(_maquetteMinimale(idEcu: 'u1'))),
        _invalide('double'),
      );
    });

    test('JSON illisible refusé', () {
      expect(() => parserMaquette('{'), _invalide('illisible'));
    });

    test('racine non objet refusée', () {
      expect(() => parserMaquette('[]'), _invalide('objet attendu'));
    });

    test('champ manquant refusé', () {
      final m = _maquetteMinimale()..remove('sigle');
      expect(() => parserMaquette(json(m)), _invalide('sigle'));
    });

    test('liste manquante refusée', () {
      final m = _maquetteMinimale()..remove('semestres');
      expect(() => parserMaquette(json(m)), _invalide('semestres'));
    });

    test('aucun semestre refusé', () {
      final m = _maquetteMinimale()..['semestres'] = [];
      expect(() => parserMaquette(json(m)), _invalide('Aucun semestre'));
    });

    test('semestre sans UE refusé', () {
      final m = _maquetteMinimale()
        ..['semestres'] = [
          {'numero': 1, 'ues': []},
        ];
      expect(() => parserMaquette(json(m)), _invalide('aucune UE'));
    });

    test('UE sans ECU refusée', () {
      final m = _maquetteMinimale()
        ..['semestres'] = [
          {
            'numero': 1,
            'ues': [
              {'id': 'u1', 'intitule': 'UE', 'credits': 0, 'ecus': []},
            ],
          },
        ];
      expect(() => parserMaquette(json(m)), _invalide('aucun ECU'));
    });

    test('toString de l\'exception', () {
      expect(
        const MaquetteInvalideException('x').toString(),
        'MaquetteInvalideException: x',
      );
    });
  });
}
