import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/domain/engine/moteur_calcul.dart';
import 'package:notes_lmd_esgis/domain/models/maquette.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/resultats.dart';

import '../helpers.dart';

void main() {
  final moteur = MoteurCalcul();
  const ecu = Ecu(id: 'ecu', intitule: 'ECU', coefficient: 2);
  const absent = Note.absent();

  ResultatEcu calculer({
    Note cc = const Note.nonSaisie(),
    Note et = const Note.nonSaisie(),
  }) => moteur.calculerEcu(ecu, NoteEcu(ecuId: 'ecu', cc: cc, et: et));

  group('Moyenne ECU (PV)', () {
    test('CC 15, ET 18 → 16,80', () {
      expect(calculer(cc: s('15'), et: s('18')).moyenne, d('16,80'));
    });

    test('CC 15, ET absent → 6,00, éliminatoire', () {
      final r = calculer(cc: s('15'), et: absent);
      expect(r.statut, StatutEcu.complet);
      expect(r.moyenne, d('6,00'));
      expect(r.estEliminatoire, isTrue);
    });

    test('CC absent, ET 8,5 → 5,10', () {
      expect(calculer(cc: absent, et: s('8,5')).moyenne, d('5,10'));
    });

    test('CC 17,5, ET 4,5 → 9,70', () {
      expect(calculer(cc: s('17,5'), et: s('4,5')).moyenne, d('9,70'));
    });

    test('cascade : CC 12,73, ET 12 → 12,29', () {
      // 0,4 × 12,73 + 0,6 × 12 = 12,292 → 12,29
      expect(calculer(cc: s('12,73'), et: s('12')).moyenne, d('12,29'));
    });
  });

  group('États de saisie', () {
    test('aucune note → non saisi (distinct de 0)', () {
      final r = calculer();
      expect(r.statut, StatutEcu.nonSaisi);
      expect(r.moyenne, isNull);
      expect(r.estEliminatoire, isFalse);
    });

    test('note absente de la map → non saisi', () {
      expect(moteur.calculerEcu(ecu, null).statut, StatutEcu.nonSaisi);
    });

    test('CC 15 seul → en attente, aucune alerte', () {
      final r = calculer(cc: s('15'));
      expect(r.statut, StatutEcu.enAttente);
      expect(r.moyenne, isNull);
      expect(r.estEliminatoire, isFalse);
    });

    test('ET seul → en attente', () {
      expect(calculer(et: s('3')).statut, StatutEcu.enAttente);
    });

    test('CC absent seul → en attente', () {
      expect(calculer(cc: absent).statut, StatutEcu.enAttente);
    });

    test('CC et ET absents → 0,00, complet et éliminatoire', () {
      final r = calculer(cc: absent, et: absent);
      expect(r.statut, StatutEcu.complet);
      expect(r.moyenne, d('0'));
      expect(r.estEliminatoire, isTrue);
    });

    test('CC 0 et ET 0 saisis → 0,00', () {
      expect(calculer(cc: s('0'), et: s('0')).moyenne, d('0'));
    });
  });

  group('Note éliminatoire', () {
    test('7,00 exactement n\'est pas éliminatoire', () {
      expect(calculer(cc: s('7'), et: s('7')).estEliminatoire, isFalse);
    });

    test('6,99 est éliminatoire', () {
      expect(calculer(cc: s('6,99'), et: s('6,99')).estEliminatoire, isTrue);
    });

    test('comparaison sur la valeur arrondie : 6,995 → 7,00', () {
      // 0,4 × 7,01 + 0,6 × 6,985 = 6,995 → 7,00 (précision moteur > saisie UI)
      final r = calculer(cc: s('7,01'), et: s('6,985'));
      expect(r.moyenne, d('7,00'));
      expect(r.estEliminatoire, isFalse);
    });
  });

  group('Note / NoteEcu', () {
    test('refuse une note > 20', () {
      expect(() => s('20,01'), throwsArgumentError);
    });

    test('refuse une note < 0', () {
      expect(() => s('-1'), throwsArgumentError);
    });

    test('refuse une note de rattrapage hors bornes', () {
      expect(
        () => NoteEcu(ecuId: 'x', noteRattrapage: d('21')),
        throwsArgumentError,
      );
    });

    test('valeurRetenue : saisie, absent = 0, non saisie = null', () {
      expect(s('12').valeurRetenue, d('12'));
      expect(absent.valeurRetenue, d('0'));
      expect(const Note.nonSaisie().valeurRetenue, isNull);
    });

    test('égalité et toString', () {
      expect(s('12'), s('12,00'));
      expect(s('12'), isNot(absent));
      expect(s('12').hashCode, s('12').hashCode);
      expect(
        '$absent / ${const Note.nonSaisie()} / ${s('12')}',
        'absent / non saisie / 12',
      );
      final n = NoteEcu(ecuId: 'x', cc: s('1'));
      expect(n, NoteEcu(ecuId: 'x', cc: s('1')));
      expect(n.hashCode, NoteEcu(ecuId: 'x', cc: s('1')).hashCode);
      expect(n.toString(), contains('cc: 1'));
    });

    test('copyWith', () {
      final n = NoteEcu(ecuId: 'x', cc: s('10'));
      final m = n.copyWith(et: absent);
      expect(m.cc, s('10'));
      expect(m.et, absent);
      expect(m.estComplete, isTrue);
      expect(n.copyWith(cc: s('11')).cc, s('11'));
    });
  });
}
