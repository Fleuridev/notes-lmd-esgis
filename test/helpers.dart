import 'dart:async';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:notes_lmd_esgis/data/db/app_database.dart';
import 'package:notes_lmd_esgis/domain/models/maquette.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';

/// `d('16,40')` → Decimal 16.40 (French decimal comma accepted).
Decimal d(String valeur) => Decimal.parse(valeur.replaceAll(',', '.'));

/// `s('12,5')` → Note saisie 12.5.
Note s(String valeur) => Note.saisie(d(valeur));

/// Builds a UE whose ECU `i` has coefficient `coefs[i]` (2 by default).
Ue ueDeTest(int nbEcus, {List<int>? coefs, String id = 'ue'}) => Ue(
  id: id,
  intitule: 'UE $id',
  ecus: [
    for (var i = 0; i < nbEcus; i++)
      Ecu(id: '${id}_ecu$i', intitule: 'ECU $i', coefficient: coefs?[i] ?? 2),
  ],
);

/// Notes giving each ECU of [ue] exactly the given average (CC = ET = moy).
Map<String, NoteEcu> notesPourMoyennes(Ue ue, List<String> moyennes) => {
  for (var i = 0; i < ue.ecus.length; i++)
    ue.ecus[i].id: NoteEcu(
      ecuId: ue.ecus[i].id,
      cc: s(moyennes[i]),
      et: s(moyennes[i]),
    ),
};

/// Serves assets straight from the project directory. Reads synchronously so
/// it also works inside testWidgets' fake-async zone.
final class FichierBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

/// Fresh in-memory SQLite database.
AppDatabase baseEnMemoire() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// Waits until [provider] holds a value satisfying [condition].
Future<T> attendreValeur<T>(
  ProviderContainer container,
  ProviderListenable<AsyncValue<T>> provider,
  bool Function(T valeur) condition,
) {
  final completer = Completer<T>();
  final abonnement = container.listen(provider, (_, suivant) {
    if (suivant.hasValue && !completer.isCompleted) {
      final valeur = suivant.requireValue;
      if (condition(valeur)) completer.complete(valeur);
    }
  }, fireImmediately: true);
  return completer.future
      .timeout(const Duration(seconds: 5))
      .whenComplete(abonnement.close);
}
