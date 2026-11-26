import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/saisie_note.dart';
import '../../data/providers.dart';
import '../../domain/models/maquette.dart';
import '../../domain/models/note_ecu.dart';

enum TypeNote { cc, et }

/// État d'une cellule de note : texte, focus, absent, erreur.
class ControleurCellule extends ChangeNotifier {
  ControleurCellule({required Note initiale, required this.surChangement})
    : note = initiale,
      absent = initiale.etat == EtatNote.absent,
      texte = TextEditingController(text: _texteDe(initiale));

  static const texteAbsent = 'ABS';

  final ValueChanged<Note> surChangement;
  final TextEditingController texte;
  final FocusNode focus = FocusNode();

  /// Last valid note: an invalid text never replaces it.
  Note note;
  bool absent;
  String? erreur;
  String _texteAvantAbsent = '';

  static String _texteDe(Note n) => switch (n.etat) {
    EtatNote.nonSaisie => '',
    EtatNote.absent => texteAbsent,
    EtatNote.saisie => formaterNote(n.valeur!),
  };

  void texteModifie(String valeur) {
    final brut = valeur.trim().toLowerCase();
    if (brut == 'abs') {
      _texteAvantAbsent = '';
      _marquerAbsent();
      return;
    }
    // Mid-way through typing « abs »: neither an error nor a new note.
    if (brut == 'a' || brut == 'ab') {
      erreur = null;
      notifyListeners();
      return;
    }
    switch (analyserSaisieNote(valeur)) {
      case SaisieVide():
        erreur = null;
        _appliquer(const Note.nonSaisie());
      case SaisieValide(valeur: final v):
        erreur = null;
        _appliquer(Note.saisie(v));
      case SaisieInvalide(:final message):
        erreur = message;
    }
    notifyListeners();
  }

  void basculerAbsent() {
    if (absent) {
      absent = false;
      _remplacerTexte(_texteAvantAbsent);
      texteModifie(_texteAvantAbsent);
    } else {
      _texteAvantAbsent = erreur == null ? texte.text : '';
      _marquerAbsent();
    }
  }

  void effacer() {
    absent = false;
    erreur = null;
    _texteAvantAbsent = '';
    _remplacerTexte('');
    _appliquer(const Note.nonSaisie());
    notifyListeners();
  }

  /// Applies a note changed elsewhere, without saving it again.
  void synchroniser(Note externe) {
    note = externe;
    absent = externe.etat == EtatNote.absent;
    erreur = null;
    _remplacerTexte(_texteDe(externe));
    notifyListeners();
  }

  void _marquerAbsent() {
    absent = true;
    erreur = null;
    _remplacerTexte(texteAbsent);
    _appliquer(const Note.absent());
    notifyListeners();
  }

  void _remplacerTexte(String valeur) {
    texte.value = TextEditingValue(
      text: valeur,
      selection: TextSelection.collapsed(offset: valeur.length),
    );
  }

  void _appliquer(Note nouvelle) {
    if (nouvelle == note) return;
    note = nouvelle;
    surChangement(nouvelle);
  }

  @override
  void dispose() {
    texte.dispose();
    focus.dispose();
    super.dispose();
  }
}

/// État de la saisie, commun à la page mobile et au tableau web. The result is
/// computed from these notes (no DB round trip); each change is saved in the
/// background.
class ControleurSaisie extends ChangeNotifier {
  ControleurSaisie({
    required List<Ue> ues,
    required Map<String, NoteEcu> enregistrees,
    required this.enregistrer,
    required this.surErreur,
  }) {
    for (final ue in ues) {
      for (final ecu in ue.ecus) {
        final note = enregistrees[ecu.id] ?? NoteEcu(ecuId: ecu.id);
        _notes[ecu.id] = note;
        for (final type in TypeNote.values) {
          final c = ControleurCellule(
            initiale: type == TypeNote.cc ? note.cc : note.et,
            surChangement: (n) => _modifier(ecu.id, type, n),
          );
          c.focus.addListener(() {
            if (c.focus.hasFocus && active != c) {
              active = c;
              notifyListeners();
            }
          });
          // Error messages are displayed by the table row, outside the cell.
          c.addListener(notifyListeners);
          _cellules[(ecu.id, type)] = c;
          _ordre.add(c);
        }
      }
    }
  }

  final Future<void> Function(NoteEcu note) enregistrer;
  final void Function(Object erreur) surErreur;

  final Map<String, NoteEcu> _notes = {};
  final Map<(String, TypeNote), ControleurCellule> _cellules = {};
  final List<ControleurCellule> _ordre = [];
  int _enregistrementsEnCours = 0;
  bool _dispose = false;

  /// Dernière cellule focalisée : cible des boutons ABS et Effacer.
  ControleurCellule? active;

  Map<String, NoteEcu> get notes => UnmodifiableMapView(_notes);

  ControleurCellule cellule(String ecuId, TypeNote type) =>
      _cellules[(ecuId, type)]!;

  /// Parcourt CC → ET → ECU suivant ; après la dernière cellule, ferme le
  /// clavier.
  void suivant() {
    final i = active == null ? -1 : _ordre.indexOf(active!);
    if (i == _ordre.length - 1) {
      _ordre[i].focus.unfocus();
      return;
    }
    final cible = _ordre[i + 1];
    cible.focus.requestFocus();
    final contexte = cible.focus.context;
    if (contexte != null) {
      Scrollable.ensureVisible(
        contexte,
        alignment: 0.4,
        duration: const Duration(milliseconds: 150),
      );
    }
  }

  void basculerAbsent() => active?.basculerAbsent();

  void effacer() => active?.effacer();

  /// Takes in notes saved elsewhere (the same UE edited on another screen).
  /// Skipped while a save is pending, whose value would otherwise be undone by
  /// the older state being emitted.
  void synchroniser(Map<String, NoteEcu> enregistrees) {
    if (_enregistrementsEnCours > 0) return;
    var change = false;
    for (final MapEntry(key: id, value: locale) in _notes.entries) {
      final externe = enregistrees[id] ?? NoteEcu(ecuId: id);
      final cc = cellule(id, TypeNote.cc);
      final et = cellule(id, TypeNote.et);
      var note = locale;
      if (externe.cc != locale.cc && !cc.focus.hasFocus) {
        cc.synchroniser(externe.cc);
        note = note.copyWith(cc: externe.cc);
      }
      if (externe.et != locale.et && !et.focus.hasFocus) {
        et.synchroniser(externe.et);
        note = note.copyWith(et: externe.et);
      }
      if (note != locale) {
        _notes[id] = note;
        change = true;
      }
    }
    if (change) notifyListeners();
  }

  Future<void> _modifier(String ecuId, TypeNote type, Note n) async {
    final note = type == TypeNote.cc
        ? _notes[ecuId]!.copyWith(cc: n)
        : _notes[ecuId]!.copyWith(et: n);
    _notes[ecuId] = note;
    notifyListeners();

    _enregistrementsEnCours++;
    try {
      await enregistrer(note);
    } catch (e) {
      if (!_dispose) surErreur(e);
    } finally {
      _enregistrementsEnCours--;
    }
  }

  @override
  void notifyListeners() {
    if (!_dispose) super.notifyListeners();
  }

  @override
  void dispose() {
    _dispose = true;
    for (final c in _ordre) {
      c.dispose();
    }
    super.dispose();
  }
}

/// Crée le [ControleurSaisie] une fois les notes chargées et le relie au
/// stockage.
class PorteurSaisie extends ConsumerStatefulWidget {
  const PorteurSaisie({super.key, required this.ues, required this.builder});

  final List<Ue> ues;
  final Widget Function(BuildContext context, ControleurSaisie saisie) builder;

  @override
  ConsumerState<PorteurSaisie> createState() => _PorteurSaisieState();
}

class _PorteurSaisieState extends ConsumerState<PorteurSaisie> {
  ControleurSaisie? _saisie;

  Future<void> _enregistrer(NoteEcu note) async {
    final parcours = ref.read(parcoursActifProvider).value;
    if (parcours == null) return;
    await ref.read(notesRepositoryProvider).enregistrer(parcours.id, note);
  }

  void _signalerErreur(Object erreur) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Note non enregistrée : $erreur')));
  }

  @override
  void dispose() {
    _saisie?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(notesActivesProvider, (_, suivant) {
      final notes = suivant.value;
      if (notes != null) _saisie?.synchroniser(notes);
    });
    final notes = ref.watch(notesActivesProvider);
    final saisie = _saisie;
    if (saisie != null) return widget.builder(context, saisie);

    final valeur = notes.value;
    if (valeur == null) {
      return Center(
        child: notes.hasError
            ? Text('Impossible de charger les notes : ${notes.error}')
            : const CircularProgressIndicator(),
      );
    }
    return widget.builder(
      context,
      _saisie = ControleurSaisie(
        ues: widget.ues,
        enregistrees: valeur,
        enregistrer: _enregistrer,
        surErreur: _signalerErreur,
      ),
    );
  }
}
