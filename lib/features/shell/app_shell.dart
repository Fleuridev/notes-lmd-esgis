import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../comprendre/comprendre_page.dart';
import '../dashboard/tableau_de_bord_page.dart';
import '../saisie_notes/saisie_notes_page.dart';
import 'grand_ecran.dart';
import 'navigation.dart';

/// Racine de l'application : barre de navigation sur téléphone et tablette,
/// mise en page en deux colonnes à partir de 1024 px.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) =>
          contraintes.maxWidth >= AppSizes.grandEcran
          ? const GrandEcran()
          : const _ShellMobile(),
    );
  }
}

class _ShellMobile extends ConsumerWidget {
  const _ShellMobile();

  void _ouvrirSaisie(BuildContext context, WidgetRef ref) {
    final maquette = ref.read(maquetteActiveProvider).value;
    if (maquette == null) return;
    final semestre = maquette.semestre(ref.read(semestreSelectionneProvider));
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SaisieNotesPage(semestre: semestre),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onglet = ref.watch(ongletActifProvider);
    final actif = ref.read(ongletActifProvider.notifier);
    return Scaffold(
      body: IndexedStack(
        index: onglet.index,
        children: const [TableauDeBordPage(), ComprendrePage()],
      ),
      bottomNavigationBar: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s8,
              AppSpacing.s8,
              AppSpacing.s8,
              AppSpacing.s12,
            ),
            child: Row(
              children: [
                _Destination(
                  libelle: 'Semestre',
                  actif: onglet == Onglet.semestre,
                  onTap: () => actif.choisir(Onglet.semestre),
                ),
                _Destination(
                  libelle: 'Saisie',
                  actif: false,
                  onTap: () => _ouvrirSaisie(context, ref),
                ),
                _Destination(
                  libelle: 'Comprendre',
                  actif: onglet == Onglet.comprendre,
                  onTap: () => actif.choisir(Onglet.comprendre),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Destination de la barre : une pilule or quand elle est active.
class _Destination extends StatelessWidget {
  const _Destination({
    required this.libelle,
    required this.actif,
    required this.onTap,
  });

  final String libelle;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    return Expanded(
      child: Semantics(
        selected: actif,
        child: TextButton(
          style: TextButton.styleFrom(
            shape: const StadiumBorder(),
            backgroundColor: actif ? couleurs.accent : null,
            foregroundColor: actif
                ? couleurs.onAccent
                : schema.onSurfaceVariant,
            textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: actif ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          onPressed: onTap,
          child: Text(libelle),
        ),
      ),
    );
  }
}
