import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/saisie_note.dart';
import '../../core/widgets/marque.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/providers.dart';
import '../../domain/models/maquette.dart';
import '../../domain/models/resultats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../detail_ue/detail_ue_page.dart';
import '../parcours/parcours_page.dart';
import '../saisie_notes/saisie_notes_page.dart';
import '../shell/navigation.dart';
import 'credit_ring.dart';
import 'ue_card.dart';

/// Texte du bandeau des semestres dont la composition reste à confirmer.
const texteAConfirmer =
    'le regroupement des ECU en UE de ce semestre n\'est pas encore confirmé '
    'par l\'école.';

/// UE à revoir d'abord, puis validées, puis à compléter ; l'ordre de la
/// maquette est conservé à l'intérieur de chaque groupe.
List<ResultatUe> trierParPriorite(List<ResultatUe> resultats) => [
  for (final statut in const [
    StatutUe.nonValidee,
    StatutUe.validee,
    StatutUe.incomplete,
  ])
    ...resultats.where((r) => r.statut == statut),
];

class TableauDeBordPage extends ConsumerWidget {
  const TableauDeBordPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maquette = ref.watch(maquetteActiveProvider);
    final m = maquette.value;
    final couleurs = AppColors.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The status bar stays red while the page scrolls under it.
            Container(
              height: MediaQuery.paddingOf(context).top,
              color: couleurs.marque,
            ),
            Expanded(
              child: m == null
                  ? Center(
                      child: maquette.hasError
                          ? Text(
                              'Impossible de charger la maquette.\n'
                              '${maquette.error}',
                            )
                          : const CircularProgressIndicator(),
                    )
                  : _VueSemestre(maquette: m),
            ),
          ],
        ),
      ),
    );
  }
}

/// En-tête rouge : logo, parcours, aide, crédits et choix du semestre.
class _EnTete extends ConsumerWidget {
  const _EnTete({required this.maquette, required this.resultat});

  final Maquette maquette;
  final ResultatSemestre? resultat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final couleurs = AppColors.of(context);
    final r = resultat;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s4,
        AppSpacing.s24,
      ),
      decoration: BoxDecoration(
        color: couleurs.marque,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppRadius.enTete),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const LogoEsgis(),
              const SizedBox(width: AppSpacing.s12),
              const Expanded(child: PuceParcours()),
              IconButton(
                tooltip: 'Comprendre le LMD',
                color: couleurs.onMarque,
                icon: const Icon(Icons.help_outline),
                onPressed: () => ref
                    .read(ongletActifProvider.notifier)
                    .choisir(Onglet.comprendre),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.s16),
                if (r == null)
                  SizedBox(
                    height: 112,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: couleurs.onMarque,
                      ),
                    ),
                  )
                else
                  CreditRing(resultat: r),
                const SizedBox(height: AppSpacing.s16),
                SelecteurSemestre(maquette: maquette),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// « L1 IRT · 2026-2027 ▾ » : ouvre l'écran des parcours.
class PuceParcours extends ConsumerWidget {
  const PuceParcours({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final couleurs = AppColors.of(context);
    final libelle = ref.watch(maquetteActiveProvider).value?.libelle;
    final annee = ref.watch(parcoursActifProvider).value?.anneeUniversitaire;
    final texte = [?libelle, ?annee].join(' · ');
    return Semantics(
      button: true,
      label: 'Changer de parcours, $texte',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const ParcoursPage())),
        borderRadius: BorderRadius.circular(AppRadius.badge),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.cibleTactile),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  texte,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: couleurs.onMarque),
                ),
              ),
              Icon(Icons.expand_more, size: 20, color: couleurs.onMarque),
            ],
          ),
        ),
      ),
    );
  }
}

/// Choix du semestre, à poser sur le rouge de l'en-tête.
class SelecteurSemestre extends ConsumerWidget {
  const SelecteurSemestre({super.key, required this.maquette});

  final Maquette maquette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final couleurs = AppColors.of(context);
    final actif = ref.watch(semestreSelectionneProvider);
    final style = Theme.of(context).textTheme.titleSmall;
    return Row(
      children: [
        for (final (i, s) in maquette.semestres.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Semantics(
              selected: s.numero == actif,
              child: TextButton(
                style: TextButton.styleFrom(
                  shape: const StadiumBorder(),
                  backgroundColor: s.numero == actif ? couleurs.onMarque : null,
                  // Black on the white pill, also in the dark theme.
                  foregroundColor: s.numero == actif
                      ? couleurs.onAccent
                      : couleurs.onMarque,
                  side: s.numero == actif
                      ? null
                      : BorderSide(
                          color: couleurs.onMarque.withValues(alpha: 0.7),
                        ),
                  textStyle: style,
                ),
                onPressed: () => ref
                    .read(semestreSelectionneProvider.notifier)
                    .choisir(s.numero),
                child: Text('Semestre ${s.numero}'),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Moyenne du semestre, indicative et non officielle : discrète tant qu'elle
/// n'est pas disponible.
class CarteMoyenne extends StatelessWidget {
  const CarteMoyenne({super.key, required this.resultat});

  final ResultatSemestre resultat;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    final moyenne = resultat.moyenneIndicative;
    final secondaire = texte.bodyMedium?.copyWith(
      color: schema.onSurfaceVariant,
    );
    if (moyenne == null) {
      final n = resultat.resultatsUe
          .where((r) => r.statut == StatutUe.incomplete)
          .length;
      return Text(
        'Moyenne du semestre (indicative, non officielle) : disponible quand '
        'toutes les UE seront complètes. '
        '${n > 1 ? 'Encore $n UE incomplètes.' : 'Encore $n UE incomplète.'}',
        style: secondaire,
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Moyenne du semestre', style: texte.titleSmall),
                  Text('Indicative, non officielle', style: secondaire),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Text(formaterNote(moyenne), style: texte.headlineSmall),
          ],
        ),
      ),
    );
  }
}

class _VueSemestre extends ConsumerWidget {
  const _VueSemestre({required this.maquette});

  final Maquette maquette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semestre = maquette.semestre(ref.watch(semestreSelectionneProvider));
    final async = ref.watch(resultatSemestreProvider(semestre.numero));
    // Keep showing the previous value while a new note is being recomputed.
    final resultat = async.value;
    final notes = ref.watch(notesActivesProvider).value ?? const {};
    final vide = semestre.ues
        .expand((ue) => ue.ecus)
        .every((ecu) => notes[ecu.id]?.estVide ?? true);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _EnTete(maquette: maquette, resultat: resultat),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.margeMobile),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (semestre.aConfirmer) ...[
                InfoBanner.attention(
                  context,
                  titre: 'Composition à confirmer',
                  message: texteAConfirmer,
                ),
                const SizedBox(height: AppSpacing.s12),
              ],
              FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SaisieNotesPage(semestre: semestre),
                  ),
                ),
                child: Text(
                  vide ? 'Saisir mes premières notes' : 'Saisir mes notes',
                ),
              ),
              const SizedBox(height: AppSpacing.s20),
              Semantics(
                header: true,
                child: Text(
                  'Unités d\'enseignement',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              if (resultat == null && async.hasError)
                Text('Erreur de calcul : ${async.error}')
              else if (resultat != null) ...[
                if (resultat.resultatsUe.isEmpty)
                  Text(
                    'Pas encore d\'UE pour ce semestre.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                for (final r in trierParPriorite(resultat.resultatsUe))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                    child: UeCard(
                      resultat: r,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              DetailUePage(semestre: semestre, ue: r.ue),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.s4),
                CarteMoyenne(resultat: resultat),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
