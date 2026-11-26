import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/domain/engine/moteur_calcul.dart';
import 'package:notes_lmd_esgis/domain/engine/simulateur_note_visee.dart';
import 'package:notes_lmd_esgis/domain/models/maquette.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/resultats.dart';

import '../helpers.dart';

void main() {
  final moteur = MoteurCalcul();
  final simulateur = SimulateurNoteVisee(moteur);
  const ecu = Ecu(id: 'e', intitule: 'E', coefficient: 2);
  const autre = Ecu(id: 'a', intitule: 'Autre', coefficient: 2);
  final ue = Ue(id: 'u', intitule: 'U', ecus: const [ecu, autre]);

  Decimal moyenne(Decimal cc, Decimal et) => moteur
      .calculerEcu(
        ecu,
        NoteEcu(ecuId: 'e', cc: Note.saisie(cc), et: Note.saisie(et)),
      )
      .moyenne!;

  group('pourAtteindre', () {
    test('tient compte de l\'arrondi : CC 6,99 → ET 7,00 pour 7', () {
      expect(simulateur.pourAtteindre(d('6,99'), d('7')), isA<SeuilNote>());
      final r = simulateur.pourAtteindre(d('6,99'), d('7')) as SeuilNote;
      expect(r.note, d('7'));
    });

    test('CC 10 → 5,00 pour 7 et 10,00 pour 10', () {
      expect(
        (simulateur.pourAtteindre(d('10'), d('7')) as SeuilNote).note,
        d('5'),
      );
      expect(
        (simulateur.pourAtteindre(d('10'), d('10')) as SeuilNote).note,
        d('10'),
      );
    });

    test('objectif déjà atteint avec ET = 0', () {
      expect(simulateur.pourAtteindre(d('20'), d('7')), isA<SeuilAtteint>());
    });

    test('au-delà de 20 → impossible, avec la note théorique', () {
      final r = simulateur.pourAtteindre(d('0'), d('20')) as SeuilImpossible;
      expect(r.noteRequise, d('33,33'));
      expect(r.ecusBloquants, isEmpty);
    });

    test('exactement 20 reste possible', () {
      // 0,4 × 5 + 0,6 × 20 = 14.
      expect(
        (simulateur.pourAtteindre(d('5'), d('14')) as SeuilNote).note,
        d('20'),
      );
    });

    test('recoupement avec le moteur sur un balayage', () {
      final pas = Decimal.parse('0.01');
      for (final cc in [
        '0',
        '3,33',
        '6,99',
        '7,01',
        '10',
        '12,73',
        '17,5',
        '20',
      ]) {
        for (final cible in ['7', '10']) {
          final r = simulateur.pourAtteindre(d(cc), d(cible));
          switch (r) {
            case SeuilAtteint():
              expect(moyenne(d(cc), d('0')) >= d(cible), isTrue);
            case SeuilNote(:final note):
              expect(moyenne(d(cc), note) >= d(cible), isTrue, reason: cc);
              expect(moyenne(d(cc), note - pas) < d(cible), isTrue, reason: cc);
            case SeuilImpossible():
              expect(moyenne(d(cc), d('20')) < d(cible), isTrue, reason: cc);
            case SeuilIndisponible():
              fail('inattendu');
          }
        }
      }
    });
  });

  group('pourValiderUe', () {
    Map<String, NoteEcu> autreA(String moy) => {
      'a': NoteEcu(ecuId: 'a', cc: s(moy), et: s(moy)),
    };

    StatutUe statut(Decimal cc, Decimal et, Map<String, NoteEcu> notes) =>
        moteur.calculerUe(ue, {
          ...notes,
          'e': NoteEcu(ecuId: 'e', cc: Note.saisie(cc), et: Note.saisie(et)),
        }).statut;

    test('arrondi en cascade : autre ECU à 12, CC 10 → ET 6,65', () {
      final notes = autreA('12');
      final r = simulateur.pourValiderUe(ue, ecu, d('10'), notes) as SeuilNote;
      expect(r.note, d('6,65'));
      expect(statut(d('10'), d('6,65'), notes), StatutUe.validee);
      expect(statut(d('10'), d('6,64'), notes), StatutUe.nonValidee);
    });

    test('la note éliminatoire prime sur la moyenne', () {
      // L'autre ECU à 20 suffirait pour la moyenne, mais il faut rester à 7.
      final notes = autreA('20');
      final r = simulateur.pourValiderUe(ue, ecu, d('5'), notes) as SeuilNote;
      expect(r.note, d('8,33'));
      expect(statut(d('5'), d('8,33'), notes), StatutUe.validee);
      expect(statut(d('5'), d('8,32'), notes), StatutUe.nonValidee);
    });

    test('déjà validée quelle que soit la note d\'ET', () {
      expect(
        simulateur.pourValiderUe(ue, ecu, d('20'), autreA('20')),
        isA<SeuilAtteint>(),
      );
    });

    test('impossible : il faudrait plus de 20', () {
      final r =
          simulateur.pourValiderUe(ue, ecu, d('0'), autreA('7'))
              as SeuilImpossible;
      expect(r.noteRequise, d('21,65'));
    });

    test('autre ECU éliminatoire → impossible, avec sa raison', () {
      final r =
          simulateur.pourValiderUe(ue, ecu, d('20'), autreA('6,60'))
              as SeuilImpossible;
      expect(r.noteRequise, isNull);
      expect(r.ecusBloquants.single.ecu.intitule, 'Autre');
    });

    test('autre ECU incomplet → indisponible, avec son nom', () {
      final r =
          simulateur.pourValiderUe(ue, ecu, d('10'), {
                'a': NoteEcu(ecuId: 'a', cc: s('12')),
              })
              as SeuilIndisponible;
      expect(r.ecusManquants.single.intitule, 'Autre');
      expect(
        simulateur.pourValiderUe(ue, ecu, d('10'), const {}),
        isA<SeuilIndisponible>(),
      );
    });

    test('coefficients différents', () {
      const e3 = Ecu(id: 'e3', intitule: 'E3', coefficient: 3);
      const a1 = Ecu(id: 'a1', intitule: 'A1', coefficient: 1);
      final u = Ue(id: 'u2', intitule: 'U2', ecus: const [e3, a1]);
      final notes = {'a1': NoteEcu(ecuId: 'a1', cc: s('16'), et: s('16'))};
      final r = simulateur.pourValiderUe(u, e3, d('8'), notes) as SeuilNote;
      StatutUe avec(String et) => moteur.calculerUe(u, {
        ...notes,
        'e3': NoteEcu(ecuId: 'e3', cc: s('8'), et: s(et)),
      }).statut;
      expect(avec('${r.note}'), StatutUe.validee);
      expect(avec('${r.note - Decimal.parse('0.01')}'), StatutUe.nonValidee);
    });
  });
}
