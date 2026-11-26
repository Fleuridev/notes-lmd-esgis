import 'package:flutter/services.dart';

import '../../domain/models/maquette.dart';
import 'maquette_parser.dart';

/// Maquettes disponibles dans les assets, indexées par identifiant.
const Map<String, String> maquettesDisponibles = {
  'l1_irt': 'assets/maquettes/l1_irt.json',
};

/// Loads and validates a maquette bundled as an asset.
/// Throws [MaquetteInvalideException] if the file is inconsistent.
Future<Maquette> chargerMaquette(String id, {AssetBundle? bundle}) async {
  final chemin = maquettesDisponibles[id];
  if (chemin == null) {
    throw MaquetteInvalideException('Maquette inconnue : $id');
  }
  final source = await (bundle ?? rootBundle).loadString(chemin);
  return parserMaquette(source);
}
