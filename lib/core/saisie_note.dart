import 'package:decimal/decimal.dart';

import 'constantes.dart';

/// Nombre maximal de décimales accepté à la saisie (le moteur, lui, garde
/// toute la précision).
const int decimalesSaisie = 2;

/// Result of parsing a note text field.
sealed class ResultatSaisie {
  const ResultatSaisie();
}

/// Champ vide.
final class SaisieVide extends ResultatSaisie {
  const SaisieVide();
}

final class SaisieValide extends ResultatSaisie {
  const SaisieValide(this.valeur);
  final Decimal valeur;
}

final class SaisieInvalide extends ResultatSaisie {
  const SaisieInvalide(this.message);
  final String message;
}

final _format = RegExp(r'^(\d+)(?:[.,](\d*))?$');

/// Parses a note typed by the user: comma or dot as decimal separator, at most
/// [decimalesSaisie] decimals, bounded to 0–20. A trailing separator ("12,")
/// is accepted so the field doesn't flag an error mid-typing.
ResultatSaisie analyserSaisieNote(String texte) {
  final brut = texte.trim();
  if (brut.isEmpty) return const SaisieVide();

  final m = _format.firstMatch(brut);
  if (m == null) {
    return const SaisieInvalide('Format invalide (ex. 12,5)');
  }
  final decimales = m.group(2) ?? '';
  if (decimales.length > decimalesSaisie) {
    return const SaisieInvalide('$decimalesSaisie décimales au maximum');
  }

  final valeur = Decimal.parse(
    decimales.isEmpty ? m.group(1)! : '${m.group(1)}.$decimales',
  );
  if (valeur < noteMin || valeur > noteMax) {
    return const SaisieInvalide('La note doit être comprise entre 0 et 20');
  }
  return SaisieValide(valeur);
}

/// `12.5` → « 12,50 ».
String formaterNote(Decimal valeur) =>
    valeur.toStringAsFixed(decimalesSaisie).replaceAll('.', ',');
