import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/data/db/app_database.dart';
import 'package:notes_lmd_esgis/data/repositories/parcours_repository.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late ParcoursRepository repo;

  setUp(() {
    db = baseEnMemoire();
    repo = ParcoursRepository(db);
  });

  tearDown(() => db.close());

  Future<int?> actif() async =>
      (await repo.surveillerParcoursActif().first)?.id;

  test('aucun parcours actif avant l\'onboarding', () async {
    expect(await actif(), isNull);
    expect(await repo.tous(), isEmpty);
  });

  test('creer rend le parcours actif', () async {
    final p = await repo.creer(
      maquetteId: 'l1_irt',
      anneeUniversitaire: '2024-2025',
    );
    final lu = await repo.surveillerParcoursActif().first;
    expect(lu, p);
    expect(lu!.maquetteId, 'l1_irt');
    expect(lu.anneeUniversitaire, '2024-2025');
  });

  test('changer de parcours actif', () async {
    final a = await repo.creer(
      maquetteId: 'l1_irt',
      anneeUniversitaire: '2024-2025',
    );
    final b = await repo.creer(
      maquetteId: 'l1_irt',
      anneeUniversitaire: '2025-2026',
    );
    expect(await actif(), b.id);
    await repo.activer(a.id);
    expect(await actif(), a.id);
    expect(await repo.tous(), [a, b]);
  });

  test('supprimer le parcours actif → plus de parcours actif', () async {
    final a = await repo.creer(
      maquetteId: 'l1_irt',
      anneeUniversitaire: '2024-2025',
    );
    await repo.supprimer(a.id);
    expect(await actif(), isNull);
    expect(await repo.tous(), isEmpty);
  });

  test('supprimer un parcours inactif garde l\'actif', () async {
    final a = await repo.creer(
      maquetteId: 'l1_irt',
      anneeUniversitaire: '2024-2025',
    );
    final b = await repo.creer(
      maquetteId: 'l1_irt',
      anneeUniversitaire: '2025-2026',
    );
    await repo.supprimer(a.id);
    expect(await actif(), b.id);
  });

  group('année universitaire', () {
    for (final annee in [
      '2024',
      '2024-2026',
      '2025-2024',
      '24-25',
      '2024/2025',
    ]) {
      test('« $annee » refusée', () {
        expect(
          () => repo.creer(maquetteId: 'l1_irt', anneeUniversitaire: annee),
          throwsArgumentError,
        );
      });
    }

    test('« 2024-2025 » acceptée', () {
      expect(
        () => ParcoursRepository.verifierAnneeUniversitaire('2024-2025'),
        returnsNormally,
      );
    });
  });
}
