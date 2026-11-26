import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/saisie_note.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/providers.dart';
import '../../domain/models/maquette.dart';
import '../../domain/models/resultats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import 'etat_saisie.dart';
import 'grade_cell.dart';

const _lEcuMin = 260.0;
const _lCoef = 64.0;
const _lNote = 104.0;
const _lMoyenne = 96.0;
const _lStatut = 150.0;
const _lFixes = _lCoef + 2 * _lNote + _lMoyenne + _lStatut;

/// Tableau de saisie sur grand écran : une ligne par ECU.
class TableauSaisieLarge extends StatelessWidget {
  const TableauSaisieLarge({super.key, required this.semestre});

  final Semestre semestre;

  @override
  Widget build(BuildContext context) {
    return PorteurSaisie(
      ues: semestre.ues,
      builder: (context, saisie) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BarreOutils(saisie: saisie),
          const SizedBox(height: AppSpacing.s12),
          _Tableau(semestre: semestre, saisie: saisie),
        ],
      ),
    );
  }
}

class _BarreOutils extends StatelessWidget {
  const _BarreOutils({required this.saisie});

  final ControleurSaisie saisie;

  @override
  Widget build(BuildContext context) {
    const hauteur = Size(96, AppSizes.cibleTactile);
    // Tapping a button must not count as a tap outside the focused cell.
    return TextFieldTapRegion(
      child: ListenableBuilder(
        listenable: saisie,
        builder: (context, _) {
          final aCellule = saisie.active != null;
          return Wrap(
            spacing: AppSpacing.s8,
            children: [
              Semantics(
                label: 'Marquer absent',
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: hauteur),
                  onPressed: aCellule ? saisie.basculerAbsent : null,
                  child: const Text('ABS'),
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: hauteur),
                onPressed: aCellule ? saisie.effacer : null,
                child: const Text('Effacer'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Tableau extends ConsumerStatefulWidget {
  const _Tableau({required this.semestre, required this.saisie});

  final Semestre semestre;
  final ControleurSaisie saisie;

  @override
  ConsumerState<_Tableau> createState() => _TableauState();
}

class _TableauState extends ConsumerState<_Tableau> {
  final _defilement = ScrollController();

  @override
  void dispose() {
    _defilement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final moteur = ref.watch(moteurCalculProvider);
    final saisie = widget.saisie;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.carte),
      ),
      child: LayoutBuilder(
        builder: (context, contraintes) {
          final largeur = max(contraintes.maxWidth, _lEcuMin + _lFixes);
          return Scrollbar(
            controller: _defilement,
            child: SingleChildScrollView(
              controller: _defilement,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: largeur,
                child: ListenableBuilder(
                  listenable: saisie,
                  builder: (context, _) {
                    final s = moteur.calculerSemestre(
                      widget.semestre,
                      saisie.notes,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _LigneEnTetes(),
                        for (final r in s.resultatsUe) ...[
                          _LigneUe(resultat: r),
                          for (final e in r.resultatsEcu)
                            _LigneEcu(resultat: e, saisie: saisie),
                        ],
                        _LigneTotal(resultat: s),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Lays out the columns of a table row.
Widget _ligne({
  required Widget ecu,
  required Widget coef,
  required Widget cc,
  required Widget et,
  required Widget moyenne,
  required Widget statut,
}) {
  Widget cellule(double largeur, Widget enfant) => SizedBox(
    width: largeur,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      child: enfant,
    ),
  );
  return Row(
    children: [
      Expanded(child: ecu),
      cellule(_lCoef, coef),
      cellule(_lNote, cc),
      cellule(_lNote, et),
      cellule(_lMoyenne, moyenne),
      cellule(_lStatut, statut),
    ],
  );
}

class _LigneEnTetes extends StatelessWidget {
  const _LigneEnTetes();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    Text t(String s, {TextAlign a = TextAlign.center}) =>
        Text(s, style: style, textAlign: a);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s12,
          AppSpacing.s8,
          AppSpacing.s12,
        ),
        child: _ligne(
          ecu: t('UE / ECU', a: TextAlign.start),
          coef: t('Coef'),
          cc: t('CC'),
          et: t('ET'),
          moyenne: t('Moy.', a: TextAlign.end),
          statut: t('Statut', a: TextAlign.start),
        ),
      ),
    );
  }
}

class _LigneUe extends StatelessWidget {
  const _LigneUe({required this.resultat});

  final ResultatUe resultat;

  @override
  Widget build(BuildContext context) {
    final r = resultat;
    final texte = Theme.of(context).textTheme;
    return Container(
      color: AppColors.of(context).background,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s12,
        AppSpacing.s12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${r.ue.intitule} · ${r.ue.credits} crédits',
              style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Text(
            r.moyenne == null
                ? 'Moyenne UE : —'
                : 'Moyenne UE : ${formaterNote(r.moyenne!)}',
            style: texte.titleSmall,
          ),
          const SizedBox(width: AppSpacing.s12),
          StatusChipUe(r.statut, longue: true),
        ],
      ),
    );
  }
}

class _LigneEcu extends StatelessWidget {
  const _LigneEcu({required this.resultat, required this.saisie});

  final ResultatEcu resultat;
  final ControleurSaisie saisie;

  @override
  Widget build(BuildContext context) {
    final ecu = resultat.ecu;
    final cc = saisie.cellule(ecu.id, TypeNote.cc);
    final et = saisie.cellule(ecu.id, TypeNote.et);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s8,
        AppSpacing.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ligne(
            ecu: Text(
              ecu.intitule,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
            coef: Text(
              '${ecu.coefficient}',
              textAlign: TextAlign.center,
              semanticsLabel: 'Coefficient ${ecu.coefficient}',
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
            statut: Align(
              alignment: Alignment.centerLeft,
              child: StatusChipEcu(resultat),
            ),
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

class _LigneTotal extends StatelessWidget {
  const _LigneTotal({required this.resultat});

  final ResultatSemestre resultat;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.titleSmall;
    final moyenne = resultat.moyenneIndicative;
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: schema.onSurface, width: 2)),
      ),
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Wrap(
        spacing: AppSpacing.s24,
        runSpacing: AppSpacing.s4,
        children: [
          Text(
            'Crédits acquis : ${resultat.creditsAcquis} / '
            '${resultat.creditsTotal}',
            style: style,
          ),
          Text(
            moyenne == null
                ? 'Moyenne indicative : —'
                : 'Moyenne indicative : ${formaterNote(moyenne)} '
                      '(non officielle)',
            style: style,
          ),
        ],
      ),
    );
  }
}
