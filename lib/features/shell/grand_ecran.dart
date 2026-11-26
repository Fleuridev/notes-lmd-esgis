import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/marque.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/providers.dart';
import '../../domain/models/maquette.dart';
import '../../domain/models/resultats.dart';
import '../../core/saisie_note.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../comprendre/comprendre_page.dart';
import '../dashboard/credit_ring.dart';
import '../dashboard/tableau_de_bord_page.dart';
import '../detail_ue/detail_ue_page.dart';
import '../detail_ue/explications.dart';
import '../saisie_notes/tableau_saisie_large.dart';
import '../simulateur/simulateur_page.dart';
import 'navigation.dart';

/// Mise en page web : le semestre à gauche, la saisie à droite.
class GrandEcran extends ConsumerWidget {
  const GrandEcran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maquette = ref.watch(maquetteActiveProvider);
    final m = maquette.value;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BarreHaut(maquette: m),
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
                : _Colonnes(maquette: m),
          ),
        ],
      ),
    );
  }
}

class _BarreHaut extends ConsumerWidget {
  const _BarreHaut({required this.maquette});

  final Maquette? maquette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final couleurs = AppColors.of(context);
    final texte = Theme.of(context).textTheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final m = maquette;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: couleurs.marque,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s24,
            vertical: AppSpacing.s8,
          ),
          child: Row(
            children: [
              const LogoEsgis(hauteur: AppSizes.logoWeb),
              const SizedBox(width: AppSpacing.s16),
              Text(
                'Notes LMD',
                style: texte.titleLarge?.copyWith(color: couleurs.onMarque),
              ),
              const SizedBox(width: AppSpacing.s8),
              const BadgeBeta(),
              const SizedBox(width: AppSpacing.s16),
              const Flexible(child: PuceParcours()),
              const Spacer(),
              _LienBarre(texte: 'Semestre', actif: true, onTap: () {}),
              if (m != null)
                _LienBarre(
                  texte: 'Note visée',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SimulateurPage(
                        semestre: m.semestre(
                          ref.read(semestreSelectionneProvider),
                        ),
                      ),
                    ),
                  ),
                ),
              _LienBarre(
                texte: 'Comprendre le LMD',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ComprendrePage(afficherRetour: true),
                  ),
                ),
              ),
              IconButton(
                tooltip: sombre
                    ? 'Passer en thème clair'
                    : 'Passer en thème sombre',
                color: couleurs.onMarque,
                icon: Icon(sombre ? Icons.light_mode : Icons.dark_mode),
                onPressed: () => ref
                    .read(modeThemeProvider.notifier)
                    .choisir(sombre ? ThemeMode.light : ThemeMode.dark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LienBarre extends StatelessWidget {
  const _LienBarre({
    required this.texte,
    required this.onTap,
    this.actif = false,
  });

  final String texte;
  final VoidCallback onTap;
  final bool actif;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      child: Semantics(
        selected: actif,
        child: TextButton(
          style: TextButton.styleFrom(
            backgroundColor: actif ? couleurs.accent : null,
            foregroundColor: actif ? couleurs.onAccent : couleurs.onMarque,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          ),
          onPressed: onTap,
          child: Text(texte),
        ),
      ),
    );
  }
}

class _Colonnes extends ConsumerWidget {
  const _Colonnes({required this.maquette});

  final Maquette maquette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semestre = maquette.semestre(ref.watch(semestreSelectionneProvider));
    final parcoursId = ref.watch(parcoursActifProvider).value?.id;
    final async = ref.watch(resultatSemestreProvider(semestre.numero));
    final resultat = async.value;
    final texte = Theme.of(context).textTheme;

    // Narrow left column until the table's 778 px fit beside a wider one.
    final largeurGauche = MediaQuery.sizeOf(context).width >= 1280
        ? 400.0
        : 320.0;
    final couleurs = AppColors.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.contenuMax),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: largeurGauche + AppSpacing.margeWeb,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margeWeb,
                  AppSpacing.margeWeb,
                  0,
                  AppSpacing.margeWeb,
                ),
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.s20),
                    decoration: BoxDecoration(
                      color: couleurs.marque,
                      borderRadius: BorderRadius.circular(AppRadius.enTete),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (resultat != null) ...[
                          CreditRing(resultat: resultat),
                          const SizedBox(height: AppSpacing.s16),
                        ],
                        SelecteurSemestre(maquette: maquette),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  if (resultat == null)
                    Center(
                      child: async.hasError
                          ? Text('Erreur de calcul : ${async.error}')
                          : const CircularProgressIndicator(),
                    )
                  else ...[
                    _ListeCompacte(semestre: semestre, resultat: resultat),
                    const SizedBox(height: AppSpacing.s16),
                    CarteMoyenne(resultat: resultat),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s24),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  0,
                  AppSpacing.margeWeb,
                  AppSpacing.margeWeb,
                  AppSpacing.margeWeb,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Saisie des notes · Semestre ${semestre.numero}',
                        style: texte.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    if (semestre.aConfirmer) ...[
                      InfoBanner.attention(
                        context,
                        titre: 'Composition à confirmer',
                        message: texteAConfirmer,
                      ),
                      const SizedBox(height: AppSpacing.s12),
                    ],
                    TableauSaisieLarge(
                      key: ValueKey('${parcoursId}_${semestre.numero}'),
                      semestre: semestre,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListeCompacte extends ConsumerWidget {
  const _ListeCompacte({required this.semestre, required this.resultat});

  final Semestre semestre;
  final ResultatSemestre resultat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final regles = ref.watch(moteurCalculProvider).regles;
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, r) in trierParPriorite(resultat.resultatsUe).indexed)
            Semantics(
              container: true,
              button: true,
              excludeSemantics: true,
              label: semantiqueUe(r, regles),
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DetailUePage(semestre: semestre, ue: r.ue),
                  ),
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: AppSpacing.s8,
                  ),
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : Border(top: BorderSide(color: schema.outlineVariant)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(r.ue.intitule, style: texte.bodyMedium),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      if (r.moyenne != null) ...[
                        Text(
                          formaterNote(r.moyenne!),
                          style: texte.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                      ],
                      StatusChipUe(r.statut),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
