import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/saisie_note.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/providers.dart';
import '../../domain/engine/simulateur_note_visee.dart';
import '../../domain/models/maquette.dart';
import '../../domain/models/note_ecu.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../detail_ue/explications.dart';

/// Simulateur « note visée » (DESIGN.md §6.5). Le CC modifiable reste local :
/// rien n'est enregistré.
class SimulateurPage extends ConsumerStatefulWidget {
  const SimulateurPage({super.key, required this.semestre, this.ecuId});

  final Semestre semestre;
  final String? ecuId;

  @override
  ConsumerState<SimulateurPage> createState() => _SimulateurPageState();
}

class _SimulateurPageState extends ConsumerState<SimulateurPage> {
  final _cc = TextEditingController();
  String? _ecuId;
  Decimal? _ccSimule;
  String? _erreurCc;
  final _cleChampCc = GlobalKey();

  @override
  void dispose() {
    _cc.dispose();
    super.dispose();
  }

  void _choisir(Ecu ecu, Decimal cc) {
    setState(() {
      _ecuId = ecu.id;
      _ccSimule = cc;
      _erreurCc = null;
      _cc.text = formaterNote(cc);
    });
    _allerAuChampCc();
  }

  /// The ECU list can be long: bring the CC field and results into view once
  /// an ECU is chosen.
  void _allerAuChampCc() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexte = _cleChampCc.currentContext;
      if (contexte == null) return;
      Scrollable.ensureVisible(
        contexte,
        alignment: 0.05,
        duration: const Duration(milliseconds: 250),
      );
    });
  }

  void _ccModifie(String texte) {
    setState(() {
      switch (analyserSaisieNote(texte)) {
        case SaisieVide():
          _ccSimule = null;
          _erreurCc = null;
        case SaisieValide(:final valeur):
          _ccSimule = valeur;
          _erreurCc = null;
        case SaisieInvalide(:final message):
          _ccSimule = null;
          _erreurCc = message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final schema = Theme.of(context).colorScheme;
    final asyncNotes = ref.watch(notesActivesProvider);
    final notes = asyncNotes.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Note visée')),
      body: notes == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                // Not a lazy list: the CC field must be reachable by its key.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.margeMobile),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Quelle note d\'ET me faut-il ?',
                        style: texte.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        'La simulation ne modifie pas vos notes.',
                        style: texte.bodyLarge?.copyWith(
                          color: schema.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      ..._contenu(notes),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  List<Widget> _contenu(Map<String, NoteEcu> notes) {
    final eligibles = [
      for (final ue in widget.semestre.ues)
        for (final ecu in ue.ecus)
          if (notes[ecu.id]?.cc.etat == EtatNote.saisie) (ue: ue, ecu: ecu),
    ];
    if (eligibles.isEmpty) {
      return [
        InfoBanner.info(
          context,
          message:
              'Saisissez d\'abord le CC d\'un ECU du '
              '${widget.semestre.libelle} pour simuler la note d\'ET.',
        ),
      ];
    }

    if (_ecuId == null || !eligibles.any((e) => e.ecu.id == _ecuId)) {
      final initial = eligibles.firstWhere(
        (e) => e.ecu.id == widget.ecuId,
        orElse: () => eligibles.first,
      );
      _ecuId = initial.ecu.id;
      _ccSimule = notes[initial.ecu.id]!.cc.valeur;
      _erreurCc = null;
      _cc.text = formaterNote(_ccSimule!);
      if (widget.ecuId != null) _allerAuChampCc();
    }
    final choix = eligibles.firstWhere((e) => e.ecu.id == _ecuId);
    final texte = Theme.of(context).textTheme;

    return [
      Semantics(
        header: true,
        child: Text('Choisissez un ECU', style: texte.titleMedium),
      ),
      const SizedBox(height: AppSpacing.s8),
      RadioGroup<String>(
        groupValue: _ecuId,
        onChanged: (id) {
          final e = eligibles.firstWhere((x) => x.ecu.id == id);
          _choisir(e.ecu, notes[e.ecu.id]!.cc.valeur!);
        },
        child: Column(
          children: [
            for (final e in eligibles)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                child: _CarteEcu(
                  ecu: e.ecu,
                  sousTitre:
                      '${e.ue.intitule} · CC '
                      '${formaterNote(notes[e.ecu.id]!.cc.valeur!)}',
                  selectionne: e.ecu.id == _ecuId,
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.s8),
      KeyedSubtree(
        key: _cleChampCc,
        child: _ChampCc(
          controleur: _cc,
          erreur: _erreurCc,
          onChanged: _ccModifie,
        ),
      ),
      const SizedBox(height: AppSpacing.s24),
      Semantics(
        header: true,
        child: Text('Note d\'ET minimale', style: texte.titleMedium),
      ),
      const SizedBox(height: AppSpacing.s8),
      ..._resultats(choix.ue, choix.ecu, notes),
    ];
  }

  List<Widget> _resultats(Ue ue, Ecu ecu, Map<String, NoteEcu> notes) {
    final moteur = ref.watch(moteurCalculProvider);
    final regles = moteur.regles;
    final simulateur = SimulateurNoteVisee(moteur);
    final cc = _ccSimule;
    final eliminatoire = formaterSeuil(regles.noteEliminatoireECU);
    final seuil = formaterSeuil(regles.seuilValidationUE);

    return [
      _CarteResultat(
        titre: 'Pour atteindre $eliminatoire',
        sousTitre: 'Éviter la note éliminatoire',
        seuil: cc == null
            ? null
            : simulateur.pourAtteindre(cc, regles.noteEliminatoireECU),
      ),
      const SizedBox(height: AppSpacing.s8),
      _CarteResultat(
        titre: 'Pour atteindre $seuil',
        sousTitre: 'Moyenne de l\'ECU',
        seuil: cc == null
            ? null
            : simulateur.pourAtteindre(cc, regles.seuilValidationUE),
      ),
      const SizedBox(height: AppSpacing.s8),
      _CarteResultat(
        titre: 'Pour valider l\'UE',
        sousTitre:
            'Moyenne de l\'UE au moins $seuil et aucun ECU sous $eliminatoire, '
            'compte tenu des autres ECU',
        seuil: cc == null ? null : simulateur.pourValiderUe(ue, ecu, cc, notes),
      ),
    ];
  }
}

class _CarteEcu extends StatelessWidget {
  const _CarteEcu({
    required this.ecu,
    required this.sousTitre,
    required this.selectionne,
  });

  final Ecu ecu;
  final String sousTitre;
  final bool selectionne;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    final registre = RadioGroup.maybeOf<String>(context);
    return Material(
      color: schema.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.carte),
        side: selectionne
            ? BorderSide(color: couleurs.selection, width: 2)
            : const BorderSide(color: Colors.transparent, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => registre?.onChanged(ecu.id),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s8,
              vertical: AppSpacing.s8,
            ),
            child: Row(
              children: [
                Radio<String>(value: ecu.id),
                const SizedBox(width: AppSpacing.s4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ecu.intitule, style: texte.labelLarge),
                      Text(
                        sousTitre,
                        style: texte.bodyMedium?.copyWith(
                          color: schema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChampCc extends StatelessWidget {
  const _ChampCc({
    required this.controleur,
    required this.erreur,
    required this.onChanged,
  });

  final TextEditingController controleur;
  final String? erreur;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final texte = Theme.of(context).textTheme;
    final bordure = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.cellule),
      borderSide: BorderSide(
        color: erreur == null ? couleurs.selection : couleurs.nvText,
        width: 2,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('CC simulé', style: texte.labelLarge),
        const SizedBox(height: AppSpacing.s8),
        Row(
          children: [
            SizedBox(
              width: 120,
              child: Semantics(
                label: 'CC simulé',
                child: TextField(
                  controller: controleur,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    LengthLimitingTextInputFormatter(5),
                  ],
                  style: texte.titleLarge,
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8,
                      vertical: 13,
                    ),
                    enabledBorder: bordure,
                    focusedBorder: bordure,
                  ),
                  onChanged: onChanged,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text('/ 20', style: texte.bodyLarge),
          ],
        ),
        if (erreur != null) ...[
          const SizedBox(height: AppSpacing.s8),
          Semantics(
            liveRegion: true,
            child: Text(
              erreur!,
              style: texte.bodyMedium?.copyWith(color: couleurs.nvText),
            ),
          ),
        ],
      ],
    );
  }
}

/// Résultat d'un objectif (DESIGN.md §5.8).
class _CarteResultat extends StatelessWidget {
  const _CarteResultat({
    required this.titre,
    required this.sousTitre,
    required this.seuil,
  });

  final String titre;
  final String sousTitre;

  /// `null` sans CC valide.
  final SeuilEt? seuil;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;

    final (Color fond, Color? contour, Color encre) = switch (seuil) {
      SeuilAtteint() => (couleurs.vBg, null, couleurs.vText),
      SeuilImpossible() => (couleurs.nvBg, couleurs.nvText, couleurs.nvText),
      _ => (schema.surface, null, schema.onSurface),
    };
    final style20 = texte.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
      color: encre,
    );
    final (Widget valeur, String? precision) = switch (seuil) {
      null => (
        Text('—', style: style20),
        'Saisissez un CC valide pour calculer ce seuil.',
      ),
      SeuilAtteint() => (
        Text('Atteint', style: style20),
        'Objectif atteint quelle que soit la note d\'ET',
      ),
      SeuilNote(:final note) => (
        Text(
          formaterNote(note),
          style: texte.headlineMedium?.copyWith(color: encre),
        ),
        null,
      ),
      SeuilImpossible(:final noteRequise, :final ecusBloquants) => (
        Text('Impossible', style: style20),
        ecusBloquants.isNotEmpty
            ? '${ecusBloquants.map((e) => e.ecu.intitule).join(', ')} : déjà '
                  'sous la note éliminatoire'
            : noteRequise != null
            ? 'Il faudrait ${formaterNote(noteRequise)} sur 20'
            : 'Aucune note d\'ET ne permet d\'atteindre cet objectif',
      ),
      SeuilIndisponible(:final ecusManquants) => (
        Text('—', style: style20),
        'Saisissez d\'abord '
            '${ecusManquants.map((e) => e.intitule).join(', ')} pour calculer '
            'ce seuil.',
      ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: fond,
        border: contour == null
            ? null
            : Border.all(
                color: contour,
                width: seuil is SeuilImpossible ? 1.5 : 1,
              ),
        borderRadius: BorderRadius.circular(AppRadius.carte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      style: texte.titleMedium?.copyWith(color: encre),
                    ),
                    Text(
                      sousTitre,
                      style: texte.bodyMedium?.copyWith(
                        color: seuil is SeuilAtteint || seuil is SeuilImpossible
                            ? encre
                            : schema.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              valeur,
            ],
          ),
          if (precision != null) ...[
            const SizedBox(height: AppSpacing.s8),
            Text(
              precision,
              style: texte.bodyMedium?.copyWith(
                color: seuil is SeuilAtteint || seuil is SeuilImpossible
                    ? encre
                    : schema.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
