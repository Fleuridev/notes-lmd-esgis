import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/annee_universitaire.dart';
import '../../core/widgets/marque.dart';
import '../../core/widgets/pointilles.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/providers.dart';
import '../../domain/models/resultats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../dashboard/credit_ring.dart';

const _maquetteId = 'l1_irt';

/// Accueil en 2 étapes : choix du parcours, puis présentation (DESIGN.md §6.1).
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _etape = 1;
  late String _annee = anneeUniversitaireCourante(DateTime.now());
  bool _enCours = false;

  Future<void> _commencer() async {
    setState(() => _enCours = true);
    try {
      await ref
          .read(parcoursRepositoryProvider)
          .creer(maquetteId: _maquetteId, anneeUniversitaire: _annee);
    } catch (e) {
      if (!mounted) return;
      setState(() => _enCours = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de créer le parcours : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EnTete(etape: _etape),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: _etape == 1
                    ? _EtapeParcours(
                        annee: _annee,
                        onAnnee: (a) => setState(() => _annee = a),
                        onContinuer: () => setState(() => _etape = 2),
                      )
                    : _EtapePresentation(
                        enCours: _enCours,
                        onCommencer: _commencer,
                        onRetour: () => setState(() => _etape = 1),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EnTete extends StatelessWidget {
  const _EnTete({required this.etape});

  final int etape;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final texte = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: couleurs.marque,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const LogoEsgis(hauteur: AppSizes.logoGrand),
                    const Spacer(),
                    Text(
                      '$etape / 2',
                      semanticsLabel: 'Étape $etape sur 2',
                      style: texte.labelLarge?.copyWith(
                        color: couleurs.onMarque,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s12),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Notes LMD',
                        style: texte.titleMedium?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: couleurs.onMarque,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    const BadgeBeta(),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Défilement du contenu, avec les boutons fixés en bas.
class _Etape extends StatelessWidget {
  const _Etape({required this.contenu, required this.boutons});

  final List<Widget> contenu;
  final List<Widget> boutons;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.margeMobile),
            children: contenu,
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margeMobile,
              AppSpacing.s8,
              AppSpacing.margeMobile,
              AppSpacing.s16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: boutons,
            ),
          ),
        ),
      ],
    );
  }
}

class _EtapeParcours extends StatelessWidget {
  const _EtapeParcours({
    required this.annee,
    required this.onAnnee,
    required this.onContinuer,
  });

  final String annee;
  final ValueChanged<String> onAnnee;
  final VoidCallback onContinuer;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    return _Etape(
      contenu: [
        Semantics(
          header: true,
          child: Text(
            'Vos notes LMD, enfin lisibles.',
            style: texte.displaySmall,
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Text(
          'Saisissez vos notes : l\'application calcule vos moyennes, vos UE '
          'validées et vos crédits.',
          style: texte.bodyLarge?.copyWith(color: schema.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.s24),
        Text('Votre filière', style: texte.titleMedium),
        const SizedBox(height: AppSpacing.s8),
        Semantics(
          inMutuallyExclusiveGroup: true,
          checked: true,
          label: 'L1 IRT, Licence 1, Informatique Réseaux et Télécommunication',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              color: schema.surface,
              border: Border.all(color: couleurs.selection, width: 2),
              borderRadius: BorderRadius.circular(AppRadius.carte),
            ),
            child: Row(
              children: [
                Icon(Icons.radio_button_checked, color: couleurs.selection),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('L1 IRT', style: texte.titleMedium),
                      Text(
                        'Licence 1 · Informatique Réseaux et Télécommunication',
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
        const SizedBox(height: AppSpacing.s8),
        BordurePointillee(
          couleur: schema.outline,
          rayon: AppRadius.carte,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Row(
              children: [
                Icon(Icons.lock_outline, color: schema.onSurfaceVariant),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Text(
                    'Autres filières — Bientôt disponibles',
                    style: texte.bodyMedium?.copyWith(
                      color: schema.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        Text('Année universitaire', style: texte.titleMedium),
        const SizedBox(height: AppSpacing.s8),
        SelecteurAnnee(annee: annee, onChanged: onAnnee),
        const SizedBox(height: AppSpacing.s16),
        InfoBanner.info(
          context,
          icone: Icons.lock_outline,
          titre: 'Hors ligne, sans compte',
          message:
              'vos notes restent sur cet appareil et ne sont envoyées nulle '
              'part.',
        ),
      ],
      boutons: [
        FilledButton(onPressed: onContinuer, child: const Text('Continuer')),
      ],
    );
  }
}

/// Liste déroulante de l'année universitaire, partagée avec l'écran parcours.
class SelecteurAnnee extends StatelessWidget {
  const SelecteurAnnee({
    super.key,
    required this.annee,
    required this.onChanged,
  });

  final String annee;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Année universitaire',
      child: DropdownMenu<String>(
        expandedInsets: EdgeInsets.zero,
        initialSelection: annee,
        requestFocusOnTap: false,
        inputDecorationTheme: Theme.of(context).inputDecorationTheme,
        onSelected: (a) {
          if (a != null) onChanged(a);
        },
        dropdownMenuEntries: [
          for (final a in anneesUniversitairesProposees(DateTime.now()))
            DropdownMenuEntry(value: a, label: a),
        ],
      ),
    );
  }
}

class _EtapePresentation extends StatelessWidget {
  const _EtapePresentation({
    required this.enCours,
    required this.onCommencer,
    required this.onRetour,
  });

  final bool enCours;
  final VoidCallback onCommencer;
  final VoidCallback onRetour;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final couleurs = AppColors.of(context);
    return _Etape(
      contenu: [
        Semantics(
          header: true,
          child: Text(
            'Trois réponses, en quelques secondes.',
            style: texte.displaySmall,
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        _CartePresentation(
          titre: 'Combien de crédits ai-je acquis ?',
          texte: 'Un anneau sur 30 crédits vous le montre d\'un coup d\'œil.',
          illustration: AnneauCredits(
            piste: Theme.of(context).colorScheme.surfaceContainer,
            acquis: 8,
            total: 30,
            taille: 64,
            epaisseur: 8,
            child: Center(child: Text('8', style: texte.titleMedium)),
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        const _CartePresentation(
          titre: 'Quelles UE sont validées ?',
          texte: 'Chaque UE affiche son statut, avec une icône et un texte.',
          enDessous: Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              StatusChipUe(StatutUe.validee, longue: true),
              StatusChipUe(StatutUe.nonValidee, longue: true),
              StatusChipUe(StatutUe.incomplete),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        _CartePresentation(
          titre: 'Pourquoi une UE n\'est-elle pas validée ?',
          texte: 'La cause est expliquée en langage simple.',
          enDessous: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.s12),
            decoration: BoxDecoration(
              color: couleurs.nvBg,
              borderRadius: BorderRadius.circular(AppRadius.cellule),
            ),
            child: Text(
              'Structures de données : 6,60 < 7 (note éliminatoire)',
              style: texte.bodyMedium?.copyWith(color: couleurs.nvText),
            ),
          ),
        ),
      ],
      boutons: [
        FilledButton(
          onPressed: enCours ? null : onCommencer,
          child: const Text('Commencer'),
        ),
        const SizedBox(height: AppSpacing.s4),
        TextButton(onPressed: onRetour, child: const Text('Retour')),
      ],
    );
  }
}

class _CartePresentation extends StatelessWidget {
  const _CartePresentation({
    required this.titre,
    required this.texte,
    this.illustration,
    this.enDessous,
  });

  final String titre;
  final String texte;
  final Widget? illustration;
  final Widget? enDessous;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (illustration != null) ...[
                  illustration!,
                  const SizedBox(width: AppSpacing.s12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titre, style: style.titleMedium),
                      const SizedBox(height: AppSpacing.s4),
                      Text(texte, style: style.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            if (enDessous != null) ...[
              const SizedBox(height: AppSpacing.s12),
              enDessous!,
            ],
          ],
        ),
      ),
    );
  }
}
