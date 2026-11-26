import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/models/maquette.dart';
import '../../domain/models/resultats.dart';
import '../../theme/app_dimensions.dart';
import 'etat_saisie.dart';
import 'grade_cell.dart';

/// Saisie des notes sur téléphone : uniquement le formulaire.
/// Shows either the whole semestre or a single UE ([ue]).
class SaisieNotesPage extends StatelessWidget {
  const SaisieNotesPage({super.key, required this.semestre, this.ue});

  final Semestre semestre;

  /// Une seule UE ; `null` = tout le semestre.
  final Ue? ue;

  @override
  Widget build(BuildContext context) {
    final ues = ue == null ? semestre.ues : [ue!];
    return Scaffold(
      appBar: AppBar(title: Text('Saisie des notes · ${semestre.libelle}')),
      body: PorteurSaisie(
        ues: ues,
        builder: (context, saisie) => Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.margeMobile),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: _TableauSaisie(ues: ues, saisie: saisie),
                  ),
                ),
              ),
            ),
            _BarreActions(saisie: saisie),
          ],
        ),
      ),
    );
  }
}

/// Colonnes numériques d'une carte d'UE. Below 340 dp of table width they
/// shrink so the ECU name keeps some room and nothing scrolls sideways.
final class _Grille {
  factory _Grille(double largeur) {
    final echelle = largeur >= 340 ? 1.0 : (largeur / 340).clamp(0.8, 1.0);
    return _Grille._(62 * echelle, 50 * echelle);
  }

  const _Grille._(this.note, this.moyenne);

  static const ecart = 8.0;

  final double note;
  final double moyenne;

  Widget ligne({
    required Widget ecu,
    required Widget cc,
    required Widget et,
    required Widget moyenne,
  }) => Row(
    children: [
      Expanded(child: ecu),
      const SizedBox(width: ecart),
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: note, child: cc),
            const SizedBox(width: ecart),
            SizedBox(width: note, child: et),
            const SizedBox(width: ecart),
            SizedBox(width: this.moyenne, child: moyenne),
          ],
        ),
      ),
    ],
  );
}

class _TableauSaisie extends ConsumerWidget {
  const _TableauSaisie({required this.ues, required this.saisie});

  final List<Ue> ues;
  final ControleurSaisie saisie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moteur = ref.watch(moteurCalculProvider);
    return LayoutBuilder(
      builder: (context, contraintes) {
        final grille = _Grille(contraintes.maxWidth - 2 * _CarteUe.marge);
        return ListenableBuilder(
          listenable: saisie,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, ue) in ues.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.s12),
                _CarteUe(
                  ue: ue,
                  resultat: moteur.calculerUe(ue, saisie.notes),
                  saisie: saisie,
                  grille: grille,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CarteUe extends StatelessWidget {
  const _CarteUe({
    required this.ue,
    required this.resultat,
    required this.saisie,
    required this.grille,
  });

  static const marge = 14.0;

  final Ue ue;
  final ResultatUe resultat;
  final ControleurSaisie saisie;
  final _Grille grille;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    final secondaire = texte.bodyMedium?.copyWith(
      color: schema.onSurfaceVariant,
    );
    Widget titre(String t, {TextAlign a = TextAlign.center}) =>
        Text(t, style: secondaire, textAlign: a);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        marge,
        AppSpacing.s12,
        marge,
        AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: schema.surface,
        borderRadius: BorderRadius.circular(AppRadius.carte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  ue.intitule,
                  style: texte.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Text('${ue.credits} crédits', style: secondaire),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Semantics(
            header: true,
            child: grille.ligne(
              ecu: titre('ECU', a: TextAlign.start),
              cc: titre('CC'),
              et: titre('ET'),
              moyenne: titre('Moy.', a: TextAlign.end),
            ),
          ),
          for (final (i, ecu) in ue.ecus.indexed)
            _LigneEcu(
              ecu: ecu,
              resultat: resultat.resultatsEcu[i],
              saisie: saisie,
              grille: grille,
            ),
        ],
      ),
    );
  }
}

class _LigneEcu extends StatelessWidget {
  const _LigneEcu({
    required this.ecu,
    required this.resultat,
    required this.saisie,
    required this.grille,
  });

  final Ecu ecu;
  final ResultatEcu resultat;
  final ControleurSaisie saisie;
  final _Grille grille;

  @override
  Widget build(BuildContext context) {
    final cc = saisie.cellule(ecu.id, TypeNote.cc);
    final et = saisie.cellule(ecu.id, TypeNote.et);
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.s4),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          grille.ligne(
            ecu: Text(
              ecu.intitule,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
            cc: GradeCell(
              key: ValueKey('${ecu.id}_cc'),
              controleur: cc,
              libelle: '${ecu.intitule}, CC',
              indication: '—',
              surSuivant: saisie.suivant,
            ),
            et: GradeCell(
              key: ValueKey('${ecu.id}_et'),
              controleur: et,
              libelle: '${ecu.intitule}, ET',
              indication: '—',
              surSuivant: saisie.suivant,
            ),
            moyenne: CelluleMoyenne(resultat: resultat),
          ),
          for (final erreur in [cc.erreur, et.erreur])
            if (erreur != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s8),
                child: MessageErreurCellule(erreur),
              ),
        ],
      ),
    );
  }
}

/// Barre fixe au-dessus du clavier : ABS · Effacer · Suivant.
class _BarreActions extends StatelessWidget {
  const _BarreActions({required this.saisie});

  final ControleurSaisie saisie;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme.titleSmall;
    OutlinedButton contour(String t, VoidCallback? action) => OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(72, AppSizes.cibleTactile),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
        textStyle: texte,
      ),
      onPressed: action,
      child: Text(t),
    );
    // Tapping a button must not count as a tap outside the focused cell.
    return TextFieldTapRegion(
      child: ColoredBox(
        color: schema.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margeMobile,
              AppSpacing.s12,
              AppSpacing.margeMobile,
              AppSpacing.s12,
            ),
            child: ListenableBuilder(
              listenable: saisie,
              builder: (context, _) {
                final aCellule = saisie.active != null;
                return Row(
                  children: [
                    Semantics(
                      label: 'Marquer absent',
                      child: contour(
                        'ABS',
                        aCellule ? saisie.basculerAbsent : null,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    contour('Effacer', aCellule ? saisie.effacer : null),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            AppSizes.cibleTactile,
                            AppSizes.cibleTactile,
                          ),
                        ),
                        onPressed: saisie.suivant,
                        child: const Text('Suivant'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
