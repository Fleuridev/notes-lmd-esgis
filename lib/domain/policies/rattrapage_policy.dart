import 'package:decimal/decimal.dart';

import '../models/note_ecu.dart';

/// Façon dont une note de rattrapage modifie la moyenne d'un ECU.
///
/// Règle en attente de confirmation par l'école : seule [AucunRattrapage]
/// existe pour la bêta.
abstract interface class RattrapagePolicy {
  /// Retourne la moyenne d'ECU à retenir après prise en compte éventuelle de
  /// [note].noteRattrapage. [moyenneInitiale] est déjà arrondie.
  Decimal moyenneRetenue(Decimal moyenneInitiale, NoteEcu note);
}

/// Ignore la note de rattrapage.
final class AucunRattrapage implements RattrapagePolicy {
  const AucunRattrapage();

  @override
  Decimal moyenneRetenue(Decimal moyenneInitiale, NoteEcu note) =>
      moyenneInitiale;
}
