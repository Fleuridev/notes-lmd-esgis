import 'dart:async';

import 'package:notes_lmd_esgis/data/repositories/notes_repository.dart';
import 'package:notes_lmd_esgis/data/repositories/parcours_repository.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/parcours.dart';

/// In-memory stand-ins for widget tests: drift needs real async, which
/// testWidgets' fake-async zone doesn't provide.
class FauxParcoursRepository implements ParcoursRepository {
  FauxParcoursRepository({Parcours? actif, List<Parcours>? autres})
    : actif = actif,
      existants = [?actif, ...?autres];

  Parcours? actif;
  final List<Parcours> existants;
  final _flux = StreamController<Parcours?>.broadcast();

  @override
  Stream<Parcours?> surveillerParcoursActif() async* {
    yield actif;
    yield* _flux.stream;
  }

  @override
  Future<List<Parcours>> tous() async => List.of(existants);

  @override
  Future<Parcours> creer({
    required String maquetteId,
    required String anneeUniversitaire,
  }) async {
    final p = Parcours(
      id: existants.length + 1,
      maquetteId: maquetteId,
      anneeUniversitaire: anneeUniversitaire,
    );
    existants.add(p);
    _flux.add(actif = p);
    return p;
  }

  @override
  Future<void> activer(int id) async {
    _flux.add(actif = existants.firstWhere((p) => p.id == id));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class FauxNotesRepository implements NotesRepository {
  final Map<int, Map<String, NoteEcu>> parParcours = {};
  final _flux = StreamController<int>.broadcast();

  /// Notes du parcours 1.
  Map<String, NoteEcu> get notes => parParcours[1] ?? const {};

  @override
  Stream<Map<String, NoteEcu>> surveillerNotes(int parcoursId) async* {
    yield Map.of(parParcours[parcoursId] ?? const {});
    await for (final id in _flux.stream) {
      if (id == parcoursId) yield Map.of(parParcours[id] ?? const {});
    }
  }

  @override
  Future<void> enregistrer(int parcoursId, NoteEcu note) async {
    final notes = parParcours.putIfAbsent(parcoursId, () => {});
    if (note.estVide) {
      notes.remove(note.ecuId);
    } else {
      notes[note.ecuId] = note;
    }
    _flux.add(parcoursId);
  }

  @override
  Future<void> effacer(int parcoursId, String ecuId) =>
      enregistrer(parcoursId, NoteEcu(ecuId: ecuId));
}
