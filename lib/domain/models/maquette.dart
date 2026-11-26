/// Structure pédagogique (maquette) d'une filière : semestres → UE → ECU.
library;

/// Élément constitutif d'une UE. Son coefficient est égal à ses crédits.
final class Ecu {
  const Ecu({
    required this.id,
    required this.intitule,
    required this.coefficient,
  });

  final String id;
  final String intitule;
  final int coefficient;

  @override
  String toString() => 'Ecu($id, coef $coefficient)';
}

/// Unité d'enseignement. Ses crédits sont la somme des coefficients de ses ECU.
final class Ue {
  Ue({required this.id, required this.intitule, required List<Ecu> ecus})
    : ecus = List.unmodifiable(ecus);

  final String id;
  final String intitule;
  final List<Ecu> ecus;

  int get credits => ecus.fold(0, (total, ecu) => total + ecu.coefficient);

  @override
  String toString() => 'Ue($id, $credits crédits)';
}

final class Semestre {
  Semestre({
    required this.numero,
    required List<Ue> ues,
    this.aConfirmer = false,
  }) : ues = List.unmodifiable(ues);

  final int numero;
  final List<Ue> ues;

  /// Vrai si le regroupement des ECU en UE reste à confirmer par l'école.
  final bool aConfirmer;

  int get credits => ues.fold(0, (total, ue) => total + ue.credits);

  String get libelle => 'S$numero';
}

final class Maquette {
  Maquette({
    required this.id,
    required this.niveau,
    required this.filiere,
    required this.sigle,
    required List<Semestre> semestres,
  }) : semestres = List.unmodifiable(semestres);

  final String id;

  /// Ex. « L1 ».
  final String niveau;

  /// Ex. « Informatique Réseaux et Télécommunication ».
  final String filiere;

  /// Ex. « IRT ».
  final String sigle;

  final List<Semestre> semestres;

  String get libelle => '$niveau $sigle';

  Semestre semestre(int numero) =>
      semestres.firstWhere((s) => s.numero == numero);
}
