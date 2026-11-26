import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../../domain/models/note_ecu.dart';
import '../db/app_database.dart';

/// Notes saisies, par parcours. Toutes les valeurs restent en local.
// Not `final`: widget tests substitute an in-memory fake.
class NotesRepository {
  NotesRepository(this._db);

  final AppDatabase _db;

  /// Notes du parcours, indexées par identifiant d'ECU.
  Stream<Map<String, NoteEcu>> surveillerNotes(int parcoursId) => _db.notesDao
      .surveillerParcours(parcoursId)
      .map((lignes) => {for (final l in lignes) l.ecuId: _versDomaine(l)});

  /// Upsert. A note with nothing filled in is deleted instead of stored.
  Future<void> enregistrer(int parcoursId, NoteEcu note) {
    if (note.estVide && note.noteRattrapage == null) {
      return effacer(parcoursId, note.ecuId);
    }
    return _db.notesDao.enregistrer(
      TableNotesEcuCompanion.insert(
        parcoursId: parcoursId,
        ecuId: note.ecuId,
        ccEtat: note.cc.etat,
        ccValeur: Value(note.cc.valeur),
        etEtat: note.et.etat,
        etValeur: Value(note.et.valeur),
        noteRattrapage: Value(note.noteRattrapage),
        misAJourLe: Value(DateTime.now()),
      ),
    );
  }

  Future<void> effacer(int parcoursId, String ecuId) =>
      _db.notesDao.supprimer(parcoursId, ecuId);

  static NoteEcu _versDomaine(NoteEcuRow l) => NoteEcu(
    ecuId: l.ecuId,
    cc: _note(l.ccEtat, l.ccValeur),
    et: _note(l.etEtat, l.etValeur),
    noteRattrapage: l.noteRattrapage,
  );

  static Note _note(EtatNote etat, Decimal? valeur) => switch (etat) {
    EtatNote.nonSaisie => const Note.nonSaisie(),
    EtatNote.absent => const Note.absent(),
    EtatNote.saisie => Note.saisie(valeur!),
  };
}
