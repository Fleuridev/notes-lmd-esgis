import '../../domain/models/parcours.dart';
import '../db/app_database.dart';

/// Parcours de l'étudiant et choix du parcours actif.
// Not `final`: widget tests substitute an in-memory fake.
class ParcoursRepository {
  ParcoursRepository(this._db);

  final AppDatabase _db;

  static const _cleParcoursActif = 'parcours_actif';
  static final _formatAnnee = RegExp(r'^(\d{4})-(\d{4})$');

  /// Émet le parcours actif, ou `null` tant que l'onboarding n'est pas fait.
  Stream<Parcours?> surveillerParcoursActif() async* {
    await for (final valeur in _db.parametresDao.surveiller(
      _cleParcoursActif,
    )) {
      final id = int.tryParse(valeur ?? '');
      final ligne = id == null ? null : await _db.parcoursDao.parId(id);
      yield ligne == null ? null : _versDomaine(ligne);
    }
  }

  Future<List<Parcours>> tous() async => [
    for (final l in await _db.parcoursDao.tous()) _versDomaine(l),
  ];

  /// Crée un parcours et le rend actif.
  /// [anneeUniversitaire] doit être de la forme « 2024-2025 ».
  Future<Parcours> creer({
    required String maquetteId,
    required String anneeUniversitaire,
  }) {
    verifierAnneeUniversitaire(anneeUniversitaire);
    return _db.transaction(() async {
      final id = await _db.parcoursDao.inserer(
        maquetteId: maquetteId,
        anneeUniversitaire: anneeUniversitaire,
      );
      await activer(id);
      return Parcours(
        id: id,
        maquetteId: maquetteId,
        anneeUniversitaire: anneeUniversitaire,
      );
    });
  }

  Future<void> activer(int id) =>
      _db.parametresDao.ecrire(_cleParcoursActif, '$id');

  /// Supprime le parcours et ses notes ; s'il était actif, plus aucun ne l'est.
  Future<void> supprimer(int id) => _db.transaction(() async {
    final actif = await _db.parametresDao.surveiller(_cleParcoursActif).first;
    if (actif == '$id') await _db.parametresDao.effacer(_cleParcoursActif);
    await _db.parcoursDao.supprimer(id);
  });

  static void verifierAnneeUniversitaire(String annee) {
    final m = _formatAnnee.firstMatch(annee);
    if (m == null || int.parse(m[2]!) != int.parse(m[1]!) + 1) {
      throw ArgumentError.value(
        annee,
        'anneeUniversitaire',
        'Format attendu : « 2024-2025 »',
      );
    }
  }

  static Parcours _versDomaine(ParcoursRow l) => Parcours(
    id: l.id,
    maquetteId: l.maquetteId,
    anneeUniversitaire: l.anneeUniversitaire,
  );
}
