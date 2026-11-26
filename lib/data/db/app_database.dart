import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/models/note_ecu.dart';
import 'daos.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [TableParcours, TableNotesEcu, TableParametres],
  daos: [ParcoursDao, NotesDao, ParametresDao],
)
class AppDatabase extends _$AppDatabase {
  /// [executor] lets tests inject an in-memory database.
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'notes_lmd',
              // Web: files in web/, downloaded from the sqlite3 and drift
              // GitHub releases. Their versions must match the resolved
              // `sqlite3` and `drift` packages (pubspec.lock).
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
