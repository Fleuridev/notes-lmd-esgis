import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/saisie_note.dart';
import '../../core/widgets/pointilles.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/providers.dart';
import '../../domain/models/maquette.dart';
import '../../domain/models/note_ecu.dart';
import '../../domain/models/resultats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../dashboard/tableau_de_bord_page.dart' show texteAConfirmer;
import '../saisie_notes/saisie_notes_page.dart';
import '../simulateur/simulateur_page.dart';
import 'explications.dart';

/// Fiche d'une UE (DESIGN.md §6.4).
class DetailUePage extends ConsumerWidget {
  const DetailUePage({super.key, required this.semestre, required this.ue});

  final Semestre semestre;
  final Ue ue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultat = ref.watch(resultatSemestreProvider(semestre.numero)).value;
    final notes = ref.watch(notesActivesProvider).value ?? const {};
    final r = resultat?.resultatsUe.firstWhere((u) => u.ue.id == ue.id);
    final texte = Theme.of(context).textTheme;
    final schema = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail de l\'UE'),
        actions: [
          IconButton(
            tooltip: 'Saisir les notes',
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SaisieNotesPage(semestre: semestre, ue: ue),
              ),
            ),
          ),
        ],
      ),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.margeMobile),
                  children: [
                    Text(ue.intitule, style: texte.headlineSmall),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'UE · ${libelleCredits(ue.credits)} · '
                      'Semestre ${semestre.numero}',
                      style: texte.bodyMedium?.copyWith(
                        color: schema.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    if (semestre.aConfirmer) ...[
                      InfoBanner.attention(
                        context,
                        titre: 'Composition à confirmer',
                        message: texteAConfirmer,
                      ),
                      const SizedBox(height: AppSpacing.s16),
                    ],
                    _BlocStatut(resultat: r),
                    const SizedBox(height: AppSpacing.s16),
                    _CartePourquoi(resultat: r),
                    if (r.statut == StatutUe.nonValidee) ...[
                      const SizedBox(height: AppSpacing.s16),
                      _CarteSimulateur(semestre: semestre, resultat: r),
                    ],
                    const SizedBox(height: AppSpacing.s24),
                    Semantics(
                      header: true,
                      child: Text('ECU', style: texte.titleMedium),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    for (final e in r.resultatsEcu)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: _CarteEcu(resultat: e, note: notes[e.ecu.id]),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _BlocStatut extends StatelessWidget {
  const _BlocStatut({required this.resultat});

  final ResultatUe resultat;

  @override
  Widget build(BuildContext context) {
    final r = resultat;
    final paire = AppColors.of(context).pour(r.statut);
    final (Widget icone, String titre) = switch (r.statut) {
      StatutUe.validee => (
        Icon(Icons.check_circle, size: 30, color: paire.texte),
        'V · Validée',
      ),
      StatutUe.nonValidee => (
        Icon(Icons.cancel, size: 30, color: paire.texte),
        'NV · Non validée',
      ),
      StatutUe.incomplete => (
        CerclePointille(couleur: paire.texte, taille: 30),
        'À compléter',
      ),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: paire.fond,
        borderRadius: BorderRadius.circular(AppRadius.carteResume),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              icone,
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  titre,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: paire.texte,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Tuile(
                    libelle: 'Moyenne de l\'UE',
                    valeur: r.moyenne == null ? '—' : formaterNote(r.moyenne!),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: _Tuile(
                    libelle: 'Crédits acquis',
                    valeur: '${r.creditsAcquis} / ${r.ue.credits}',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tuile extends StatelessWidget {
  const _Tuile({
    required this.libelle,
    required this.valeur,
    this.fond,
    this.couleur,
  });

  final String libelle;
  final String valeur;
  final Color? fond;
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: fond ?? schema.surface,
        borderRadius: BorderRadius.circular(AppRadius.cellule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            libelle,
            style: texte.bodyMedium?.copyWith(
              color: couleur ?? schema.onSurfaceVariant,
            ),
          ),
          Text(
            valeur,
            style: texte.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: couleur ?? schema.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _CartePourquoi extends ConsumerWidget {
  const _CartePourquoi({required this.resultat});

  final ResultatUe resultat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = resultat;
    final regles = ref.watch(moteurCalculProvider).regles;
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    final titre = switch (r.statut) {
      StatutUe.validee => 'Pourquoi elle est validée',
      StatutUe.nonValidee => 'Pourquoi elle n\'est pas validée',
      StatutUe.incomplete => 'Ce qu\'il reste à saisir',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titre, style: texte.titleMedium),
            const SizedBox(height: AppSpacing.s8),
            Text(expliquerUe(r, regles), style: texte.bodyLarge),
            for (final c in conditionsValidation(r, regles)) ...[
              const SizedBox(height: AppSpacing.s12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    c.remplie ? Icons.check_circle : Icons.cancel,
                    size: 22,
                    color: c.remplie ? couleurs.vText : couleurs.nvText,
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.libelle, style: texte.labelLarge),
                        Text(
                          [
                            c.remplie ? 'Remplie' : 'Non remplie',
                            ?c.detail,
                          ].join(' — '),
                          style: texte.bodyMedium?.copyWith(
                            color: schema.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Accès au simulateur, sur fond or.
class _CarteSimulateur extends StatelessWidget {
  const _CarteSimulateur({required this.semestre, required this.resultat});

  final Semestre semestre;
  final ResultatUe resultat;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final bloquants = resultat.ecusBloquants;
    return Material(
      color: couleurs.accent,
      borderRadius: BorderRadius.circular(AppRadius.carte),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SimulateurPage(
              semestre: semestre,
              ecuId:
                  (bloquants.isEmpty
                          ? resultat.resultatsEcu.first
                          : bloquants.first)
                      .ecu
                      .id,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Row(
            children: [
              Icon(Icons.track_changes, color: couleurs.onAccent),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  'Quelle note me faut-il ?',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: couleurs.onAccent),
                ),
              ),
              Icon(Icons.chevron_right, color: couleurs.onAccent),
            ],
          ),
        ),
      ),
    );
  }
}

class _CarteEcu extends ConsumerWidget {
  const _CarteEcu({required this.resultat, required this.note});

  final ResultatEcu resultat;
  final NoteEcu? note;

  String _valeur(Note? n) => switch (n?.etat) {
    EtatNote.saisie => formaterNote(n!.valeur!),
    EtatNote.absent => 'ABS',
    _ => '—',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = resultat;
    final regles = ref.watch(moteurCalculProvider).regles;
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    final fondTuile = schema.surfaceContainer;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(e.ecu.intitule, style: texte.titleMedium),
            const SizedBox(height: AppSpacing.s4),
            Text(
              'Coef ${e.ecu.coefficient}',
              style: texte.bodyMedium?.copyWith(color: schema.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.s12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _Tuile(
                      libelle: 'CC',
                      valeur: _valeur(note?.cc),
                      fond: fondTuile,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: _Tuile(
                      libelle: 'ET',
                      valeur: _valeur(note?.et),
                      fond: fondTuile,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: _Tuile(
                      libelle: 'Moyenne',
                      valeur: e.moyenne == null
                          ? '—'
                          : formaterNote(e.moyenne!),
                      fond: e.estEliminatoire ? couleurs.nvBg : fondTuile,
                      couleur: e.estEliminatoire ? couleurs.nvText : null,
                    ),
                  ),
                ],
              ),
            ),
            if (e.estEliminatoire) ...[
              const SizedBox(height: AppSpacing.s8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: couleurs.nvText,
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      '${formaterNote(e.moyenne!)} < '
                      '${formaterSeuil(regles.noteEliminatoireECU)} : '
                      'note éliminatoire',
                      style: texte.bodyMedium?.copyWith(color: couleurs.nvText),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
