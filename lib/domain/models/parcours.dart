/// Inscription d'un étudiant : une maquette suivie sur une année universitaire.
final class Parcours {
  const Parcours({
    required this.id,
    required this.maquetteId,
    required this.anneeUniversitaire,
  });

  final int id;

  /// Ex. « l1_irt ».
  final String maquetteId;

  /// Ex. « 2024-2025 ».
  final String anneeUniversitaire;

  @override
  bool operator ==(Object other) =>
      other is Parcours &&
      other.id == id &&
      other.maquetteId == maquetteId &&
      other.anneeUniversitaire == anneeUniversitaire;

  @override
  int get hashCode => Object.hash(id, maquetteId, anneeUniversitaire);
}
