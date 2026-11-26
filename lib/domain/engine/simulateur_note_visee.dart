import 'package:decimal/decimal.dart';

import '../../core/arrondi.dart';
import '../../core/constantes.dart';
import '../models/maquette.dart';
import '../models/note_ecu.dart';
import '../models/resultats.dart';
import 'moteur_calcul.dart';

/// Note d'ET nécessaire pour atteindre un objectif.
sealed class SeuilEt {
  const SeuilEt();
}

/// Objectif atteint quelle que soit la note d'ET (même 0).
final class SeuilAtteint extends SeuilEt {
  const SeuilAtteint();
}

final class SeuilNote extends SeuilEt {
  const SeuilNote(this.note);

  /// Plus petite note d'ET à 2 décimales qui atteint l'objectif.
  final Decimal note;
}

final class SeuilImpossible extends SeuilEt {
  const SeuilImpossible({this.noteRequise, this.ecusBloquants = const []});

  /// Note théorique au-delà de 20, si elle existe.
  final Decimal? noteRequise;

  /// Autres ECU déjà éliminatoires : aucune note d'ET n'y changerait rien.
  final List<ResultatEcu> ecusBloquants;
}

/// Les autres ECU de l'UE ne sont pas tous complets.
final class SeuilIndisponible extends SeuilEt {
  const SeuilIndisponible(this.ecusManquants);

  final List<Ecu> ecusManquants;
}

/// Simulateur « note visée » : pur, comme le moteur dont il reprend les règles.
///
/// Searches for the threshold rather than solving the formula: an objective is
/// compared to the *rounded* average, so CC 6,99 / ET 7 (6,996) already reaches
/// 7,00. Every predicate is monotonic in ET, hence the binary search.
final class SimulateurNoteVisee {
  const SimulateurNoteVisee(this.moteur);

  final MoteurCalcul moteur;

  // Theoretical notes above this are not worth showing: 20 000,00.
  static const _centiemesMax = 2000000;
  static final _centiemesNoteMax = (noteMax * Decimal.fromInt(100)).toBigInt();

  /// Moyenne de l'ECU ≥ [cible].
  SeuilEt pourAtteindre(Decimal cc, Decimal cible) =>
      _chercher((et) => _moyenneEcu(cc, et) >= cible);

  /// UE validée compte tenu des autres ECU, tels qu'ils sont dans [notes].
  SeuilEt pourValiderUe(
    Ue ue,
    Ecu ecu,
    Decimal cc,
    Map<String, NoteEcu> notes,
  ) {
    final autres = [
      for (final e in ue.ecus)
        if (e.id != ecu.id) moteur.calculerEcu(e, notes[e.id]),
    ];
    final bloquants = autres.where((r) => r.estEliminatoire).toList();
    if (bloquants.isNotEmpty) return SeuilImpossible(ecusBloquants: bloquants);
    final manquants = autres.where((r) => !r.estComplet);
    if (manquants.isNotEmpty) {
      return SeuilIndisponible([for (final r in manquants) r.ecu]);
    }

    return _chercher((et) {
      final moyenne = _moyenneEcu(cc, et);
      if (moyenne < moteur.regles.noteEliminatoireECU) return false;
      var somme = moyenne * Decimal.fromInt(ecu.coefficient);
      var sommePoids = ecu.coefficient;
      for (final r in autres) {
        somme += r.moyenne! * Decimal.fromInt(r.ecu.coefficient);
        sommePoids += r.ecu.coefficient;
      }
      final moyenneUe = arrondirDemiSuperieur(
        somme / Decimal.fromInt(sommePoids),
        moteur.regles.decimales,
      );
      return moyenneUe >= moteur.regles.seuilValidationUE;
    });
  }

  Decimal _moyenneEcu(Decimal cc, Decimal et) {
    final r = moteur.regles;
    return arrondirDemiSuperieur(
      (r.poidsCC * cc + r.poidsET * et).toRational(),
      r.decimales,
    );
  }

  SeuilEt _chercher(bool Function(Decimal et) atteint) {
    bool centiemesOk(int c) => atteint(_note(c));

    if (centiemesOk(0)) return const SeuilAtteint();

    var haut = _centiemesNoteMax.toInt();
    while (!centiemesOk(haut)) {
      haut *= 2;
      if (haut > _centiemesMax) return const SeuilImpossible();
    }
    var bas = 0; // never reaches the objective; `haut` always does
    while (haut - bas > 1) {
      final milieu = (bas + haut) ~/ 2;
      if (centiemesOk(milieu)) {
        haut = milieu;
      } else {
        bas = milieu;
      }
    }
    final note = _note(haut);
    return note > noteMax
        ? SeuilImpossible(noteRequise: note)
        : SeuilNote(note);
  }

  static Decimal _note(int centiemes) => Decimal.fromInt(centiemes).shift(-2);
}
