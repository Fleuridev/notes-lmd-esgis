import 'package:decimal/decimal.dart';

import '../../core/constantes.dart';

enum EtatNote {
  /// Rien n'a encore été renseigné.
  nonSaisie,

  /// Une valeur sur 20 a été saisie.
  saisie,

  /// L'étudiant était absent : la note vaut 0.
  absent,
}

/// Une note de CC ou d'ET, avec son état de saisie.
final class Note {
  const Note.nonSaisie() : etat = EtatNote.nonSaisie, valeur = null;

  const Note.absent() : etat = EtatNote.absent, valeur = null;

  /// The engine keeps full precision; the 2-decimal limit is a UI concern.
  Note.saisie(Decimal this.valeur) : etat = EtatNote.saisie {
    if (valeur! < noteMin || valeur! > noteMax) {
      throw ArgumentError.value(
        valeur,
        'valeur',
        'La note doit être entre 0 et 20',
      );
    }
  }

  final EtatNote etat;

  /// Non nulle si et seulement si [etat] vaut [EtatNote.saisie].
  final Decimal? valeur;

  /// Saisie ou absent.
  bool get estRenseignee => etat != EtatNote.nonSaisie;

  /// Valeur prise en compte dans le calcul : la note saisie, 0 si absent,
  /// `null` si non saisie.
  Decimal? get valeurRetenue => switch (etat) {
    EtatNote.nonSaisie => null,
    EtatNote.saisie => valeur,
    EtatNote.absent => Decimal.zero,
  };

  @override
  bool operator ==(Object other) =>
      other is Note && other.etat == etat && other.valeur == valeur;

  @override
  int get hashCode => Object.hash(etat, valeur);

  @override
  String toString() => switch (etat) {
    EtatNote.nonSaisie => 'non saisie',
    EtatNote.saisie => '$valeur',
    EtatNote.absent => 'absent',
  };
}

/// Notes d'un ECU.
final class NoteEcu {
  NoteEcu({
    required this.ecuId,
    this.cc = const Note.nonSaisie(),
    this.et = const Note.nonSaisie(),
    this.noteRattrapage,
  }) {
    final r = noteRattrapage;
    if (r != null && (r < noteMin || r > noteMax)) {
      throw ArgumentError.value(
        r,
        'noteRattrapage',
        'La note doit être entre 0 et 20',
      );
    }
  }

  final String ecuId;

  /// Contrôle continu.
  final Note cc;

  /// Examen terminal.
  final Note et;

  /// Prévu pour la suite ; ignoré tant que le rattrapage n'est pas implémenté.
  final Decimal? noteRattrapage;

  /// Ni CC ni ET renseigné.
  bool get estVide => !cc.estRenseignee && !et.estRenseignee;

  /// CC et ET renseignés (saisie ou absent) : la moyenne peut être calculée.
  bool get estComplete => cc.estRenseignee && et.estRenseignee;

  NoteEcu copyWith({Note? cc, Note? et}) => NoteEcu(
    ecuId: ecuId,
    cc: cc ?? this.cc,
    et: et ?? this.et,
    noteRattrapage: noteRattrapage,
  );

  @override
  bool operator ==(Object other) =>
      other is NoteEcu &&
      other.ecuId == ecuId &&
      other.cc == cc &&
      other.et == et &&
      other.noteRattrapage == noteRattrapage;

  @override
  int get hashCode => Object.hash(ecuId, cc, et, noteRattrapage);

  @override
  String toString() => 'NoteEcu($ecuId, cc: $cc, et: $et)';
}
