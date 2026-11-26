import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/data/db/app_database.dart';
import 'package:notes_lmd_esgis/data/repositories/notes_repository.dart';
import 'package:notes_lmd_esgis/data/repositories/parcours_repository.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late NotesRepository notes;
  late int parcoursId;

  setUp(() async {
    db = baseEnMemoire();
    notes = NotesRepository(db);
    parcoursId = (await ParcoursRepository(
      db,
    ).creer(maquetteId: 'l1_irt', anneeUniversitaire: '2024-2025')).id;
  });

  tearDown(() => db.close());

  Future<Map<String, NoteEcu>> lire([int? id]) =>
      notes.surveillerNotes(id ?? parcoursId).first;

  test('aucune note au départ', () async {
    expect(await lire(), isEmpty);
  });

  test('aller-retour saisie / absent / non saisie', () async {
    final note = NoteEcu(ecuId: 'e1', cc: s('15'), et: const Note.absent());
    final partielle = NoteEcu(ecuId: 'e2', et: s('8,5'));
    await notes.enregistrer(parcoursId, note);
    await notes.enregistrer(parcoursId, partielle);

    final lues = await lire();
    expect(lues['e1'], note);
    expect(lues['e2'], partielle);
    expect(lues['e2']!.cc.etat, EtatNote.nonSaisie);
  });

  test('valeur décimale conservée exactement (aucun REAL)', () async {
    await notes.enregistrer(
      parcoursId,
      NoteEcu(ecuId: 'e1', cc: s('12,345'), et: s('19,99')),
    );
    final lue = (await lire())['e1']!;
    expect(lue.cc.valeur, d('12.345'));
    expect(lue.et.valeur, d('19.99'));
  });

  test('note de rattrapage stockée', () async {
    await notes.enregistrer(
      parcoursId,
      NoteEcu(ecuId: 'e1', noteRattrapage: d('11')),
    );
    expect((await lire())['e1']!.noteRattrapage, d('11'));
  });

  test('enregistrer remplace la note existante', () async {
    await notes.enregistrer(parcoursId, NoteEcu(ecuId: 'e1', cc: s('10')));
    await notes.enregistrer(
      parcoursId,
      NoteEcu(ecuId: 'e1', cc: s('12'), et: s('14')),
    );
    final lues = await lire();
    expect(lues, hasLength(1));
    expect(lues['e1'], NoteEcu(ecuId: 'e1', cc: s('12'), et: s('14')));
  });

  test('une note vidée est supprimée', () async {
    await notes.enregistrer(parcoursId, NoteEcu(ecuId: 'e1', cc: s('10')));
    await notes.enregistrer(parcoursId, NoteEcu(ecuId: 'e1'));
    expect(await lire(), isEmpty);
  });

  test('effacer', () async {
    await notes.enregistrer(parcoursId, NoteEcu(ecuId: 'e1', cc: s('10')));
    await notes.effacer(parcoursId, 'e1');
    expect(await lire(), isEmpty);
  });

  test('le flux émet à chaque modification', () async {
    final emissions = notes.surveillerNotes(parcoursId).map((m) => m.length);
    final attendu = expectLater(emissions, emitsInOrder([0, 1, 2]));
    await pumpEventQueue();
    await notes.enregistrer(parcoursId, NoteEcu(ecuId: 'e1', cc: s('10')));
    await pumpEventQueue();
    await notes.enregistrer(parcoursId, NoteEcu(ecuId: 'e2', cc: s('10')));
    await attendu;
  });

  test('notes isolées par parcours et supprimées avec lui', () async {
    final parcours = ParcoursRepository(db);
    final autre = await parcours.creer(
      maquetteId: 'l1_irt',
      anneeUniversitaire: '2025-2026',
    );
    await notes.enregistrer(parcoursId, NoteEcu(ecuId: 'e1', cc: s('10')));
    await notes.enregistrer(autre.id, NoteEcu(ecuId: 'e1', cc: s('18')));

    expect((await lire())['e1']!.cc, s('10'));
    expect((await lire(autre.id))['e1']!.cc, s('18'));

    await parcours.supprimer(autre.id);
    expect(await lire(autre.id), isEmpty);
    expect(await lire(), hasLength(1));
  });

  test('contrainte : état « saisie » sans valeur refusé par la base', () async {
    await expectLater(
      db.notesDao.enregistrer(
        TableNotesEcuCompanion.insert(
          parcoursId: parcoursId,
          ecuId: 'e1',
          ccEtat: EtatNote.saisie,
          etEtat: EtatNote.absent,
          ccValeur: const Value(null),
        ),
      ),
      throwsA(anything),
    );
  });

  test('contrainte : note pour un parcours inexistant refusée', () async {
    await expectLater(
      notes.enregistrer(999, NoteEcu(ecuId: 'e1', cc: s('10'))),
      throwsA(anything),
    );
  });
}
