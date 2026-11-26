import 'package:decimal/decimal.dart';

import 'maquette.dart';

enum StatutUe {
  /// V : moyenne ≥ seuil et aucune note éliminatoire.
  validee,

  /// NV.
  nonValidee,

  /// Au moins un ECU n'est pas complet.
  incomplete,
}

enum CauseNonValidation {
  /// MOYENNE_INSUFFISANTE : moyenne de l'UE < seuil de validation.
  moyenneInsuffisante,

  /// NOTE_ELIMINATOIRE : au moins un ECU a une moyenne < note éliminatoire.
  noteEliminatoire,
}

enum StatutEcu {
  /// Ni CC ni ET renseigné.
  nonSaisi,

  /// Une seule des deux notes est renseignée : pas de moyenne officielle.
  enAttente,

  /// CC et ET renseignés (saisie ou absent).
  complet,
}

final class ResultatEcu {
  const ResultatEcu.complet({
    required this.ecu,
    required Decimal this.moyenne,
    required this.estEliminatoire,
  }) : statut = StatutEcu.complet;

  const ResultatEcu.nonSaisi(this.ecu)
    : statut = StatutEcu.nonSaisi,
      moyenne = null,
      estEliminatoire = false;

  const ResultatEcu.enAttente(this.ecu)
    : statut = StatutEcu.enAttente,
      moyenne = null,
      estEliminatoire = false;

  final Ecu ecu;
  final StatutEcu statut;

  /// Arrondie ; non nulle si et seulement si l'ECU est complet.
  final Decimal? moyenne;

  /// Alerte < note éliminatoire : uniquement sur un ECU complet.
  final bool estEliminatoire;

  bool get estComplet => statut == StatutEcu.complet;
}

final class ResultatUe {
  ResultatUe({
    required this.ue,
    required this.statut,
    required List<ResultatEcu> resultatsEcu,
    this.moyenne,
    Set<CauseNonValidation> causes = const {},
  }) : resultatsEcu = List.unmodifiable(resultatsEcu),
       causes = Set.unmodifiable(causes);

  final Ue ue;
  final StatutUe statut;
  final List<ResultatEcu> resultatsEcu;

  /// Arrondie ; `null` tant que l'UE est incomplète.
  final Decimal? moyenne;

  /// Vide sauf si [statut] vaut [StatutUe.nonValidee].
  final Set<CauseNonValidation> causes;

  bool get estValidee => statut == StatutUe.validee;

  /// Tous les crédits si l'UE est validée, 0 sinon (pas de crédits partiels).
  int get creditsAcquis => estValidee ? ue.credits : 0;

  /// ECU complets dont la moyenne est éliminatoire (même si l'UE est
  /// incomplète).
  List<ResultatEcu> get ecusBloquants =>
      resultatsEcu.where((r) => r.estEliminatoire).toList(growable: false);
}

final class ResultatSemestre {
  ResultatSemestre({
    required this.semestre,
    required List<ResultatUe> resultatsUe,
    this.moyenneIndicative,
  }) : resultatsUe = List.unmodifiable(resultatsUe);

  final Semestre semestre;
  final List<ResultatUe> resultatsUe;

  /// Moyenne indicative – non officielle. N'intervient dans aucune validation.
  /// `null` tant qu'une UE est incomplète.
  final Decimal? moyenneIndicative;

  int get creditsAcquis =>
      resultatsUe.fold(0, (total, r) => total + r.creditsAcquis);

  int get creditsTotal => semestre.credits;

  bool get estComplet =>
      resultatsUe.every((r) => r.statut != StatutUe.incomplete);
}
