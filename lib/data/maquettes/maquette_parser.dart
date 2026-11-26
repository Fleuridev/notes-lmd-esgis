import 'dart:convert';

import '../../core/constantes.dart';
import '../../domain/models/maquette.dart';

final class MaquetteInvalideException implements Exception {
  const MaquetteInvalideException(this.message);

  final String message;

  @override
  String toString() => 'MaquetteInvalideException: $message';
}

/// Parses a maquette JSON document and checks its consistency:
/// - ids are unique, coefficients are positive;
/// - each UE's declared `credits` equals the sum of its ECU coefficients;
/// - each semestre totals [creditsAttendus] credits.
///
/// Pure Dart (no Flutter), so it can be unit-tested directly.
Maquette parserMaquette(
  String source, {
  int creditsAttendus = creditsParSemestre,
}) {
  final Object? json;
  try {
    json = jsonDecode(source);
  } on FormatException catch (e) {
    throw MaquetteInvalideException('JSON illisible : ${e.message}');
  }

  final ids = <String>{};
  String idUnique(Map<String, Object?> m, String contexte) {
    final id = _champ<String>(m, 'id', contexte);
    if (!ids.add(id)) {
      throw MaquetteInvalideException('Identifiant en double : $id');
    }
    return id;
  }

  final racine = _objet(json, 'maquette');

  final semestres = [
    for (final s in _liste(racine, 'semestres', 'maquette'))
      _parserSemestre(_objet(s, 'semestre'), idUnique),
  ];
  if (semestres.isEmpty) {
    throw const MaquetteInvalideException('Aucun semestre');
  }

  for (final semestre in semestres) {
    if (semestre.credits != creditsAttendus) {
      throw MaquetteInvalideException(
        '${semestre.libelle} totalise ${semestre.credits} crédits '
        'au lieu de $creditsAttendus',
      );
    }
  }

  return Maquette(
    id: idUnique(racine, 'maquette'),
    niveau: _champ<String>(racine, 'niveau', 'maquette'),
    filiere: _champ<String>(racine, 'filiere', 'maquette'),
    sigle: _champ<String>(racine, 'sigle', 'maquette'),
    semestres: semestres,
  );
}

Semestre _parserSemestre(
  Map<String, Object?> json,
  String Function(Map<String, Object?>, String) idUnique,
) {
  final numero = _champ<int>(json, 'numero', 'semestre');
  final contexte = 'S$numero';
  final ues = [
    for (final u in _liste(json, 'ues', contexte))
      _parserUe(_objet(u, contexte), idUnique),
  ];
  if (ues.isEmpty) throw MaquetteInvalideException('$contexte : aucune UE');

  return Semestre(
    numero: numero,
    ues: ues,
    aConfirmer: (json['aConfirmer'] as bool?) ?? false,
  );
}

Ue _parserUe(
  Map<String, Object?> json,
  String Function(Map<String, Object?>, String) idUnique,
) {
  final id = idUnique(json, 'UE');
  final ecus = [
    for (final e in _liste(json, 'ecus', id))
      _parserEcu(_objet(e, id), idUnique),
  ];
  if (ecus.isEmpty) throw MaquetteInvalideException('$id : aucun ECU');

  final ue = Ue(
    id: id,
    intitule: _champ<String>(json, 'intitule', id),
    ecus: ecus,
  );
  final creditsDeclares = _champ<int>(json, 'credits', id);
  if (creditsDeclares != ue.credits) {
    throw MaquetteInvalideException(
      '$id déclare $creditsDeclares crédits mais ses ECU totalisent '
      '${ue.credits}',
    );
  }
  return ue;
}

Ecu _parserEcu(
  Map<String, Object?> json,
  String Function(Map<String, Object?>, String) idUnique,
) {
  final id = idUnique(json, 'ECU');
  final coefficient = _champ<int>(json, 'coefficient', id);
  if (coefficient <= 0) {
    throw MaquetteInvalideException('$id : coefficient $coefficient invalide');
  }
  return Ecu(
    id: id,
    intitule: _champ<String>(json, 'intitule', id),
    coefficient: coefficient,
  );
}

Map<String, Object?> _objet(Object? valeur, String contexte) {
  if (valeur is Map<String, Object?>) return valeur;
  throw MaquetteInvalideException('$contexte : objet attendu');
}

List<Object?> _liste(Map<String, Object?> json, String cle, String contexte) {
  final valeur = json[cle];
  if (valeur is List<Object?>) return valeur;
  throw MaquetteInvalideException('$contexte : liste « $cle » attendue');
}

T _champ<T>(Map<String, Object?> json, String cle, String contexte) {
  final valeur = json[cle];
  if (valeur is T) return valeur;
  throw MaquetteInvalideException(
    '$contexte : champ « $cle » manquant ou invalide',
  );
}
