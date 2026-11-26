import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/engine/moteur_calcul.dart';
import '../domain/models/maquette.dart';
import '../domain/models/note_ecu.dart';
import '../domain/models/parcours.dart';
import '../domain/models/resultats.dart';
import 'db/app_database.dart';
import 'repositories/maquette_repository.dart';
import 'repositories/notes_repository.dart';
import 'repositories/parcours_repository.dart';

// --- Infrastructure (overridden in tests) ---

final baseDeDonneesProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final maquetteRepositoryProvider = Provider<MaquetteRepository>(
  (ref) => MaquetteRepository(),
);

final parcoursRepositoryProvider = Provider<ParcoursRepository>(
  (ref) => ParcoursRepository(ref.watch(baseDeDonneesProvider)),
);

final notesRepositoryProvider = Provider<NotesRepository>(
  (ref) => NotesRepository(ref.watch(baseDeDonneesProvider)),
);

final moteurCalculProvider = Provider<MoteurCalcul>((ref) => MoteurCalcul());

// --- État de l'étudiant ---

/// `null` tant que l'onboarding n'est pas terminé.
final parcoursActifProvider = StreamProvider<Parcours?>(
  (ref) => ref.watch(parcoursRepositoryProvider).surveillerParcoursActif(),
);

final maquetteActiveProvider = FutureProvider<Maquette?>((ref) async {
  final parcours = await ref.watch(parcoursActifProvider.future);
  if (parcours == null) return null;
  return ref.watch(maquetteRepositoryProvider).charger(parcours.maquetteId);
});

/// Notes du parcours actif, indexées par identifiant d'ECU.
final notesActivesProvider = StreamProvider<Map<String, NoteEcu>>((ref) async* {
  final parcours = await ref.watch(parcoursActifProvider.future);
  if (parcours == null) {
    yield const {};
    return;
  }
  yield* ref.watch(notesRepositoryProvider).surveillerNotes(parcours.id);
});

// --- Résultats calculés ---

/// Résultat du semestre [numero] du parcours actif, recalculé à chaque
/// modification de note. `null` sans parcours actif.
final resultatSemestreProvider = FutureProvider.family<ResultatSemestre?, int>((
  ref,
  numero,
) async {
  final maquette = await ref.watch(maquetteActiveProvider.future);
  if (maquette == null) return null;
  final notes = await ref.watch(notesActivesProvider.future);
  return ref
      .watch(moteurCalculProvider)
      .calculerSemestre(maquette.semestre(numero), notes);
});
