import 'package:flutter/services.dart';

import '../../domain/models/maquette.dart';
import '../maquettes/maquette_loader.dart';

/// Loads maquettes from assets once and keeps them in memory.
final class MaquetteRepository {
  MaquetteRepository({this.bundle});

  final AssetBundle? bundle;
  final Map<String, Future<Maquette>> _cache = {};

  Iterable<String> get identifiants => maquettesDisponibles.keys;

  Future<Maquette> charger(String id) => _cache.putIfAbsent(id, () async {
    try {
      return await chargerMaquette(id, bundle: bundle);
    } catch (_) {
      _cache.remove(id); // don't keep a failed load in cache
      rethrow;
    }
  });
}
