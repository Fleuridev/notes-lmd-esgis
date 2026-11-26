import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables.dart';

part 'daos.g.dart';

@DriftAccessor(tables: [TableParcours])
class ParcoursDao extends DatabaseAccessor<AppDatabase>
    with _$ParcoursDaoMixin {
  ParcoursDao(super.attachedDatabase);

  Future<int> inserer({
    required String maquetteId,
    required String anneeUniversitaire,
  }) => into(tableParcours).insert(
    TableParcoursCompanion.insert(
      maquetteId: maquetteId,
      anneeUniversitaire: anneeUniversitaire,
    ),
  );

  Future<ParcoursRow?> parId(int id) =>
      (select(tableParcours)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<ParcoursRow>> tous() =>
      (select(tableParcours)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  Future<int> supprimer(int id) =>
      (delete(tableParcours)..where((t) => t.id.equals(id))).go();
}

@DriftAccessor(tables: [TableNotesEcu])
class NotesDao extends DatabaseAccessor<AppDatabase> with _$NotesDaoMixin {
  NotesDao(super.attachedDatabase);

  Stream<List<NoteEcuRow>> surveillerParcours(int parcoursId) => (select(
    tableNotesEcu,
  )..where((t) => t.parcoursId.equals(parcoursId))).watch();

  Future<void> enregistrer(TableNotesEcuCompanion ligne) =>
      into(tableNotesEcu).insertOnConflictUpdate(ligne);

  Future<int> supprimer(int parcoursId, String ecuId) =>
      (delete(tableNotesEcu)..where(
            (t) => t.parcoursId.equals(parcoursId) & t.ecuId.equals(ecuId),
          ))
          .go();
}

@DriftAccessor(tables: [TableParametres])
class ParametresDao extends DatabaseAccessor<AppDatabase>
    with _$ParametresDaoMixin {
  ParametresDao(super.attachedDatabase);

  Stream<String?> surveiller(String cle) => (select(
    tableParametres,
  )..where((t) => t.cle.equals(cle))).map((r) => r.valeur).watchSingleOrNull();

  Future<void> ecrire(String cle, String valeur) =>
      into(tableParametres).insertOnConflictUpdate(
        TableParametresCompanion.insert(cle: cle, valeur: valeur),
      );

  Future<int> effacer(String cle) =>
      (delete(tableParametres)..where((t) => t.cle.equals(cle))).go();
}
