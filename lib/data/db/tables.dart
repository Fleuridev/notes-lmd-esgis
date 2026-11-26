import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../../domain/models/note_ecu.dart';

/// Stores decimals as text so notes keep their exact value (never REAL).
class DecimalConverter extends TypeConverter<Decimal, String> {
  const DecimalConverter();

  @override
  Decimal fromSql(String fromDb) => Decimal.parse(fromDb);

  @override
  String toSql(Decimal value) => value.toString();
}

@DataClassName('ParcoursRow')
class TableParcours extends Table {
  @override
  String get tableName => 'parcours';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get maquetteId => text()();
  TextColumn get anneeUniversitaire => text()();
  DateTimeColumn get creeLe => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('NoteEcuRow')
class TableNotesEcu extends Table {
  @override
  String get tableName => 'notes_ecu';

  IntColumn get parcoursId =>
      integer().references(TableParcours, #id, onDelete: KeyAction.cascade)();
  TextColumn get ecuId => text()();

  TextColumn get ccEtat => textEnum<EtatNote>()();
  TextColumn get ccValeur => text().map(const DecimalConverter()).nullable()();
  TextColumn get etEtat => textEnum<EtatNote>()();
  TextColumn get etValeur => text().map(const DecimalConverter()).nullable()();

  /// Prévu pour le rattrapage ; non utilisé dans la bêta.
  TextColumn get noteRattrapage =>
      text().map(const DecimalConverter()).nullable()();

  DateTimeColumn get misAJourLe => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {parcoursId, ecuId};

  @override
  List<String> get customConstraints => [
    // A value is stored if and only if the note is « saisie ».
    "CHECK ((cc_etat = 'saisie') = (cc_valeur IS NOT NULL))",
    "CHECK ((et_etat = 'saisie') = (et_valeur IS NOT NULL))",
  ];
}

/// Clé/valeur pour les réglages de l'application (parcours actif, etc.).
@DataClassName('ParametreRow')
class TableParametres extends Table {
  @override
  String get tableName => 'parametres';

  TextColumn get cle => text()();
  TextColumn get valeur => text()();

  @override
  Set<Column> get primaryKey => {cle};
}
