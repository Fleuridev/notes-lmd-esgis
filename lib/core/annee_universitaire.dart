/// Année universitaire en cours : « 2026-2027 » à partir de septembre 2026,
/// « 2025-2026 » avant.
String anneeUniversitaireCourante(DateTime date) {
  final debut = date.month >= DateTime.september ? date.year : date.year - 1;
  return '$debut-${debut + 1}';
}

/// Années proposées à la création d'un parcours : la précédente, la courante
/// et la suivante.
List<String> anneesUniversitairesProposees(DateTime date) {
  final debut = date.month >= DateTime.september ? date.year : date.year - 1;
  return [
    for (final d in [debut - 1, debut, debut + 1]) '$d-${d + 1}',
  ];
}
