import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/data/db/app_database.dart';
import 'package:notes_lmd_esgis/data/maquettes/maquette_parser.dart';
import 'package:notes_lmd_esgis/data/providers.dart';
import 'package:notes_lmd_esgis/data/repositories/maquette_repository.dart';
import 'package:notes_lmd_esgis/domain/models/maquette.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/resultats.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = baseEnMemoire();
    container = ProviderContainer.test(
      overrides: [
        baseDeDonneesProvider.overrideWithValue(db),
        maquetteRepositoryProvider.overrideWithValue(
          MaquetteRepository(bundle: FichierBundle()),
        ),
      ],
    );
  });

  tearDown(() => db.close());

  Future<void> creerParcours() => container
      .read(parcoursRepositoryProvider)
      .creer(maquetteId: 'l1_irt', anneeUniversitaire: '2024-2025');

  Future<void> saisir(NoteEcu note) async {
    final parcours = await attendreValeur(
      container,
      parcoursActifProvider,
      (p) => p != null,
    );
    await container
        .read(notesRepositoryProvider)
        .enregistrer(parcours!.id, note);
  }

  // Riverpod 3 pauses providers nobody listens to, so the tests listen
  // (attendreValeur) instead of a bare container.read(...future).
  test('sans parcours : pas de maquette ni de résultat', () async {
    bool toujours(Object? _) => true;
    expect(
      await attendreValeur(container, parcoursActifProvider, toujours),
      isNull,
    );
    expect(
      await attendreValeur(container, maquetteActiveProvider, toujours),
      isNull,
    );
    expect(
      await attendreValeur(container, notesActivesProvider, toujours),
      isEmpty,
    );
    expect(
      await attendreValeur(container, resultatSemestreProvider(1), toujours),
      isNull,
    );
  });

  test('après onboarding : maquette L1 IRT et semestre vide', () async {
    await creerParcours();
    final maquette = await attendreValeur<Maquette?>(
      container,
      maquetteActiveProvider,
      (m) => m != null,
    );
    expect(maquette!.libelle, 'L1 IRT');

    final s2 = await attendreValeur(
      container,
      resultatSemestreProvider(2),
      (r) => r != null,
    );
    expect(s2!.semestre.aConfirmer, isTrue);
    expect(s2.creditsAcquis, 0);
  });

  test('le résultat du semestre suit les saisies en direct', () async {
    await creerParcours();
    await attendreValeur<ResultatSemestre?>(
      container,
      resultatSemestreProvider(1),
      (r) => r != null,
    );

    // UE Langages de programmation : 2 ECU, 4 crédits.
    await saisir(
      NoteEcu(ecuId: 's1_langages_bureautique', cc: s('14'), et: s('15')),
    );
    var r = await attendreValeur<ResultatSemestre?>(
      container,
      resultatSemestreProvider(1),
      (r) => r!.resultatsUe[3].resultatsEcu[0].estComplet,
    );
    expect(r!.resultatsUe[3].statut, StatutUe.incomplete);

    await saisir(NoteEcu(ecuId: 's1_langages_c', cc: s('12'), et: s('11')));
    r = await attendreValeur<ResultatSemestre?>(
      container,
      resultatSemestreProvider(1),
      (r) => r!.creditsAcquis == 4,
    );
    // (0,4 × 14 + 0,6 × 15 = 14,60  +  0,4 × 12 + 0,6 × 11 = 11,40) / 2
    expect(r!.resultatsUe[3].moyenne, d('13,00'));

    // ET devient « absent » : 0,4 × 12 = 4,80 → éliminatoire, UE perdue.
    await saisir(
      NoteEcu(ecuId: 's1_langages_c', cc: s('12'), et: const Note.absent()),
    );
    r = await attendreValeur<ResultatSemestre?>(
      container,
      resultatSemestreProvider(1),
      (r) => r!.creditsAcquis == 0,
    );
    expect(
      r!.resultatsUe[3].causes,
      contains(CauseNonValidation.noteEliminatoire),
    );
  });

  test('maquette mise en cache, échec non mis en cache', () async {
    final repo = container.read(maquetteRepositoryProvider);
    expect(repo.identifiants, contains('l1_irt'));
    expect(identical(repo.charger('l1_irt'), repo.charger('l1_irt')), isTrue);
    final echec = repo.charger('inconnue');
    await expectLater(echec, throwsA(isA<MaquetteInvalideException>()));
    final nouvelEssai = repo.charger('inconnue');
    expect(identical(echec, nouvelEssai), isFalse);
    await expectLater(nouvelEssai, throwsA(isA<MaquetteInvalideException>()));
  });
}
