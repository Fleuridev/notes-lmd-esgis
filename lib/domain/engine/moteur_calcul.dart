import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';

import '../../core/arrondi.dart';
import '../models/maquette.dart';
import '../models/note_ecu.dart';
import '../models/resultats.dart';
import '../policies/rattrapage_policy.dart';
import 'regles_calcul.dart';

/// Moteur de calcul LMD : pur, sans état, sans dépendance Flutter ni base.
///
/// Toutes les moyennes sont arrondies (demi supérieur) au fil du calcul, et les
/// comparaisons aux seuils se font sur les valeurs arrondies.
final class MoteurCalcul {
  MoteurCalcul({
    ReglesCalcul? regles,
    this.rattrapage = const AucunRattrapage(),
  }) : regles = regles ?? ReglesCalcul();

  final ReglesCalcul regles;
  final RattrapagePolicy rattrapage;

  /// Moyenne ECU = poidsCC × CC + poidsET × ET ; une note « absent » vaut 0.
  /// Elle n'est calculée que si CC et ET sont tous deux renseignés ; sinon
  /// l'ECU est « non saisi » ou « en attente », sans alerte éliminatoire.
  ResultatEcu calculerEcu(Ecu ecu, NoteEcu? note) {
    if (note == null || note.estVide) return ResultatEcu.nonSaisi(ecu);
    if (!note.estComplete) return ResultatEcu.enAttente(ecu);

    final brute =
        regles.poidsCC * note.cc.valeurRetenue! +
        regles.poidsET * note.et.valeurRetenue!;
    final moyenne = rattrapage.moyenneRetenue(
      _arrondir(brute.toRational()),
      note,
    );

    return ResultatEcu.complet(
      ecu: ecu,
      moyenne: moyenne,
      estEliminatoire: moyenne < regles.noteEliminatoireECU,
    );
  }

  /// [notes] est indexé par identifiant d'ECU ; les ECU absents de la map sont
  /// « non saisis ». L'UE reste incomplète tant qu'un ECU n'est pas complet.
  ResultatUe calculerUe(Ue ue, Map<String, NoteEcu> notes) {
    final resultatsEcu = [
      for (final ecu in ue.ecus) calculerEcu(ecu, notes[ecu.id]),
    ];

    if (resultatsEcu.any((r) => !r.estComplet)) {
      return ResultatUe(
        ue: ue,
        statut: StatutUe.incomplete,
        resultatsEcu: resultatsEcu,
      );
    }

    final moyenne = _moyennePonderee([
      for (final r in resultatsEcu) (r.moyenne!, r.ecu.coefficient),
    ]);

    final causes = <CauseNonValidation>{
      if (moyenne < regles.seuilValidationUE)
        CauseNonValidation.moyenneInsuffisante,
      if (resultatsEcu.any((r) => r.estEliminatoire))
        CauseNonValidation.noteEliminatoire,
    };

    return ResultatUe(
      ue: ue,
      statut: causes.isEmpty ? StatutUe.validee : StatutUe.nonValidee,
      resultatsEcu: resultatsEcu,
      moyenne: moyenne,
      causes: causes,
    );
  }

  /// Pas de compensation entre UE : seuls les crédits des UE validées comptent.
  /// La moyenne semestrielle est indicative et n'existe que si toutes les UE
  /// sont complètes.
  ResultatSemestre calculerSemestre(
    Semestre semestre,
    Map<String, NoteEcu> notes,
  ) {
    final resultatsUe = [for (final ue in semestre.ues) calculerUe(ue, notes)];

    final complet = resultatsUe.every((r) => r.moyenne != null);
    final moyenneIndicative = complet
        ? _moyennePonderee([
            for (final r in resultatsUe) (r.moyenne!, r.ue.credits),
          ])
        : null;

    return ResultatSemestre(
      semestre: semestre,
      resultatsUe: resultatsUe,
      moyenneIndicative: moyenneIndicative,
    );
  }

  Decimal _moyennePonderee(List<(Decimal valeur, int poids)> elements) {
    var somme = Decimal.zero;
    var sommePoids = 0;
    for (final (valeur, poids) in elements) {
      somme += valeur * Decimal.fromInt(poids);
      sommePoids += poids;
    }
    if (sommePoids == 0) {
      throw StateError('Somme des coefficients nulle');
    }
    return _arrondir(somme / Decimal.fromInt(sommePoids));
  }

  Decimal _arrondir(Rational valeur) =>
      arrondirDemiSuperieur(valeur, regles.decimales);
}
