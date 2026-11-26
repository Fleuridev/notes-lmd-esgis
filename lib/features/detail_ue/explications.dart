import 'package:decimal/decimal.dart';

import '../../core/saisie_note.dart';
import '../../domain/engine/regles_calcul.dart';
import '../../domain/models/resultats.dart';

/// « 1 crédit », « 6 crédits ».
String libelleCredits(int n) => n > 1 ? '$n crédits' : '$n crédit';

/// `10` → « 10 », `9.5` → « 9,50 ».
String formaterSeuil(Decimal valeur) =>
    valeur.isInteger ? valeur.toBigInt().toString() : formaterNote(valeur);

/// « A (6,60) », « A (6,60) et B (5,00) ».
String _listerBloquants(List<ResultatEcu> ecus) {
  final noms = [
    for (final e in ecus) '${e.ecu.intitule} (${formaterNote(e.moyenne!)})',
  ];
  if (noms.length == 1) return noms.single;
  return '${noms.sublist(0, noms.length - 1).join(', ')} et ${noms.last}';
}

/// Phrase de la fiche UE qui explique son statut en langage simple.
String expliquerUe(ResultatUe r, ReglesCalcul regles) {
  final seuil = formaterSeuil(regles.seuilValidationUE);
  final eliminatoire = formaterSeuil(regles.noteEliminatoireECU);
  final bloquants = r.ecusBloquants;

  String sousLaNote() {
    if (bloquants.length == 1) {
      final e = bloquants.single;
      return 'l\'ECU ${e.ecu.intitule} a ${formaterNote(e.moyenne!)} : c\'est '
          'sous la note éliminatoire de $eliminatoire.';
    }
    return 'les ECU ${_listerBloquants(bloquants)} sont sous la note '
        'éliminatoire de $eliminatoire.';
  }

  final uneSeule =
      'Une seule note sous $eliminatoire suffit pour que l\'UE ne soit pas '
      'validée.';

  switch (r.statut) {
    case StatutUe.validee:
      return 'Moyenne de ${formaterNote(r.moyenne!)} et aucun ECU sous '
          '$eliminatoire : les deux conditions sont remplies. L\'UE vous '
          'rapporte ses ${libelleCredits(r.ue.credits)}, définitivement '
          'acquis.';

    case StatutUe.nonValidee:
      final moyenne = formaterNote(r.moyenne!);
      final insuffisante = r.causes.contains(
        CauseNonValidation.moyenneInsuffisante,
      );
      final elimine = r.causes.contains(CauseNonValidation.noteEliminatoire);
      if (insuffisante && elimine) {
        return 'La moyenne de l\'UE ($moyenne) n\'atteint pas $seuil, et '
            '${sousLaNote()} $uneSeule';
      }
      if (elimine) {
        return 'Votre moyenne atteint $moyenne, au-dessus de $seuil. Mais '
            '${sousLaNote()} $uneSeule';
      }
      final manque = regles.seuilValidationUE - r.moyenne!;
      return 'Aucun ECU n\'est sous $eliminatoire, mais la moyenne de l\'UE '
          '($moyenne) n\'atteint pas $seuil. Il manque ${formaterNote(manque)} '
          'point de moyenne.';

    case StatutUe.incomplete:
      final manquants = r.resultatsEcu.where((e) => !e.estComplet).length;
      final base =
          'Notes manquantes pour $manquants ECU sur ${r.resultatsEcu.length} : '
          'le statut sera connu une fois CC et ET renseignés.';
      if (bloquants.isEmpty) return base;
      return '$base Mais ${sousLaNote()} L\'UE ne pourra donc pas être validée.';
  }
}

/// Une des deux conditions de validation d'une UE.
final class ConditionValidation {
  const ConditionValidation(this.libelle, this.remplie, this.detail);

  final String libelle;
  final bool remplie;

  /// Ce qui bloque ; `null` quand la fiche l'affiche déjà ailleurs.
  final String? detail;
}

/// Les deux conditions de validation d'une UE complète.
List<ConditionValidation> conditionsValidation(
  ResultatUe r,
  ReglesCalcul regles,
) {
  final moyenne = r.moyenne;
  if (moyenne == null) return const [];
  final bloquants = r.ecusBloquants;
  return [
    ConditionValidation(
      'Moyenne de l\'UE au moins ${formaterSeuil(regles.seuilValidationUE)}',
      moyenne >= regles.seuilValidationUE,
      null,
    ),
    ConditionValidation(
      'Aucun ECU sous ${formaterSeuil(regles.noteEliminatoireECU)}',
      bloquants.isEmpty,
      bloquants.isEmpty
          ? null
          : [
              for (final e in bloquants)
                '${e.ecu.intitule} : ${formaterNote(e.moyenne!)}',
            ].join(' · '),
    ),
  ];
}

/// Lignes de cause d'une carte UE, ex.
/// « Structures de données : 6,60 < 7 (note éliminatoire) ».
List<String> causesCourtes(ResultatUe r, ReglesCalcul regles) {
  final seuil = formaterSeuil(regles.seuilValidationUE);
  final eliminatoire = formaterSeuil(regles.noteEliminatoireECU);
  return [
    if (r.causes.contains(CauseNonValidation.moyenneInsuffisante))
      'Moyenne ${formaterNote(r.moyenne!)} < $seuil (moyenne insuffisante)',
    for (final e in r.ecusBloquants)
      '${e.ecu.intitule} : ${formaterNote(e.moyenne!)} < $eliminatoire '
          '(note éliminatoire)',
  ];
}

/// « Aucune note saisie », « 1 ECU sur 2 à compléter » ; `null` si l'UE est
/// complète.
String? ligneIncompletude(ResultatUe r) {
  if (r.statut != StatutUe.incomplete) return null;
  final total = r.resultatsEcu.length;
  if (r.resultatsEcu.every((e) => e.statut == StatutEcu.nonSaisi)) {
    return 'Aucune note saisie';
  }
  final manquants = r.resultatsEcu.where((e) => !e.estComplet).length;
  return '$manquants ECU sur $total à compléter';
}

/// Libellé complet d'une carte UE pour les lecteurs d'écran.
String semantiqueUe(ResultatUe r, ReglesCalcul regles) {
  final statut = switch (r.statut) {
    StatutUe.validee => 'validée',
    StatutUe.nonValidee => 'non validée',
    StatutUe.incomplete => 'incomplète',
  };
  final moyenne = r.moyenne;
  final eliminatoire = formaterSeuil(regles.noteEliminatoireECU);
  return [
    '${r.ue.intitule}, ${libelleCredits(r.ue.credits)}, '
        '${moyenne == null ? 'pas de moyenne' : 'moyenne ${formaterNote(moyenne)}'}, '
        '$statut.',
    if (r.causes.contains(CauseNonValidation.moyenneInsuffisante))
      'Moyenne inférieure à ${formaterSeuil(regles.seuilValidationUE)}.',
    for (final e in r.ecusBloquants)
      '${e.ecu.intitule} : ${formaterNote(e.moyenne!)} inférieur à '
          '$eliminatoire, note éliminatoire.',
    ?ligneIncompletude(r),
  ].join(' ');
}
