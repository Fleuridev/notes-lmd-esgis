import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';

/// Arrondi « demi supérieur » (half-up) à [decimales] chiffres, en
/// arithmétique exacte : 16,025 → 16,03.
///
/// Implemented as floor(x · 10^n + 1/2) / 10^n on rationals, so no binary
/// floating point is ever involved. Notes are never negative, so the
/// behaviour on negative values (rounds toward +∞) does not matter here.
Decimal arrondirDemiSuperieur(Rational valeur, int decimales) {
  assert(decimales >= 0);
  final facteur = Rational(BigInt.from(10).pow(decimales));
  final decale = valeur * facteur + Rational(BigInt.one, BigInt.two);
  return (Rational(decale.floor()) / facteur).toDecimal();
}
