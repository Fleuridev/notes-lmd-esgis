import 'package:decimal/decimal.dart';

/// Paramètres de calcul issus du PV de délibération S1 2024-2025.
final class ReglesCalcul {
  ReglesCalcul({
    Decimal? poidsCC,
    Decimal? poidsET,
    Decimal? seuilValidationUE,
    Decimal? noteEliminatoireECU,
    this.decimales = 2,
  }) : poidsCC = poidsCC ?? Decimal.parse('0.4'),
       poidsET = poidsET ?? Decimal.parse('0.6'),
       seuilValidationUE = seuilValidationUE ?? Decimal.fromInt(10),
       noteEliminatoireECU = noteEliminatoireECU ?? Decimal.fromInt(7) {
    if (this.poidsCC + this.poidsET != Decimal.one) {
      throw ArgumentError('poidsCC + poidsET doit valoir 1');
    }
    if (decimales < 0) {
      throw ArgumentError.value(decimales, 'decimales', 'doit être ≥ 0');
    }
  }

  final Decimal poidsCC;
  final Decimal poidsET;
  final Decimal seuilValidationUE;

  /// Une moyenne d'ECU strictement inférieure à cette note bloque l'UE.
  final Decimal noteEliminatoireECU;

  final int decimales;
}
