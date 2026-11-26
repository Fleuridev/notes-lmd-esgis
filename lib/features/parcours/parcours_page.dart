import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/annee_universitaire.dart';
import '../../data/providers.dart';
import '../../domain/models/parcours.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../onboarding/onboarding_page.dart' show SelecteurAnnee;

const _maquetteId = 'l1_irt';

/// Un parcours avec ses crédits acquis, semestre par semestre.
final class ResumeParcours {
  const ResumeParcours({
    required this.parcours,
    required this.titre,
    required this.filiere,
    required this.credits,
  });

  final Parcours parcours;
  final String titre;
  final String filiere;

  /// Ex. « S1 : 8 / 30 crédits · S2 : 0 / 30 crédits ».
  final String credits;
}

final resumesParcoursProvider =
    FutureProvider.autoDispose<List<ResumeParcours>>((ref) async {
      final moteur = ref.watch(moteurCalculProvider);
      final maquettes = ref.watch(maquetteRepositoryProvider);
      final notes = ref.watch(notesRepositoryProvider);
      final tous = await ref.watch(parcoursRepositoryProvider).tous();
      return [
        for (final p in tous)
          await () async {
            final m = await maquettes.charger(p.maquetteId);
            final n = await notes.surveillerNotes(p.id).first;
            return ResumeParcours(
              parcours: p,
              titre: '${m.libelle} · ${p.anneeUniversitaire}',
              filiere: 'Licence ${m.niveau.substring(1)} · ${m.filiere}',
              credits: [
                for (final s in m.semestres)
                  () {
                    final r = moteur.calculerSemestre(s, n);
                    return '${s.libelle} : ${r.creditsAcquis} / '
                        '${r.creditsTotal} crédits';
                  }(),
              ].join(' · '),
            );
          }(),
      ];
    });

/// « Mes parcours » (DESIGN.md §6.7).
class ParcoursPage extends ConsumerStatefulWidget {
  const ParcoursPage({super.key});

  @override
  ConsumerState<ParcoursPage> createState() => _ParcoursPageState();
}

class _ParcoursPageState extends ConsumerState<ParcoursPage> {
  int? _selection;

  Future<void> _ouvrir(int id) async {
    await ref.read(parcoursRepositoryProvider).activer(id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _creer(List<ResumeParcours> existants) async {
    final cree = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FeuilleCreation(existants: existants),
    );
    if (cree == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final schema = Theme.of(context).colorScheme;
    final resumes = ref.watch(resumesParcoursProvider);
    final actif = ref.watch(parcoursActifProvider).value?.id;
    final selection = _selection ?? actif;

    return Scaffold(
      appBar: AppBar(title: const Text('Mes parcours')),
      body: switch (resumes) {
        AsyncData(:final value) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: RadioGroup<int>(
                    groupValue: selection,
                    onChanged: (id) => setState(() => _selection = id),
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.margeMobile),
                      children: [
                        Text(
                          'Un parcours correspond à une filière et une année. '
                          'Chacun garde ses propres notes.',
                          style: texte.bodyLarge?.copyWith(
                            color: schema.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        for (final r in value)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.s8,
                            ),
                            child: _CarteParcours(
                              resume: r,
                              actif: r.parcours.id == actif,
                              selectionne: r.parcours.id == selection,
                            ),
                          ),
                      ],
                    ),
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
                      children: [
                        FilledButton(
                          onPressed: selection == null
                              ? null
                              : () => _ouvrir(selection),
                          child: const Text('Ouvrir ce parcours'),
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.add),
                          label: const Text('Créer un autre parcours'),
                          onPressed: () => _creer(value),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        AsyncError(:final error) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.margeMobile),
            child: Text('Impossible de charger les parcours : $error'),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _CarteParcours extends StatelessWidget {
  const _CarteParcours({
    required this.resume,
    required this.actif,
    required this.selectionne,
  });

  final ResumeParcours resume;
  final bool actif;
  final bool selectionne;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    final registre = RadioGroup.maybeOf<int>(context);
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
        onTap: () => registre?.onChanged(resume.parcours.id),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s8),
          child: Row(
            children: [
              Radio<int>(value: resume.parcours.id),
              const SizedBox(width: AppSpacing.s4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            resume.titre,
                            style: texte.titleMedium?.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (actif)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s8,
                              ),
                              decoration: BoxDecoration(
                                color: schema.primary,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.badge,
                                ),
                              ),
                              child: Text(
                                'Actif',
                                style: texte.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: schema.onPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        resume.filiere,
                        style: texte.bodyMedium?.copyWith(
                          color: schema.onSurfaceVariant,
                        ),
                      ),
                      Text(resume.credits, style: texte.bodyMedium),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeuilleCreation extends ConsumerStatefulWidget {
  const _FeuilleCreation({required this.existants});

  final List<ResumeParcours> existants;

  @override
  ConsumerState<_FeuilleCreation> createState() => _FeuilleCreationState();
}

class _FeuilleCreationState extends ConsumerState<_FeuilleCreation> {
  late String _annee = anneeUniversitaireCourante(DateTime.now());
  String? _erreur;
  bool _enCours = false;

  Future<void> _creer() async {
    final doublon = widget.existants.any(
      (r) =>
          r.parcours.maquetteId == _maquetteId &&
          r.parcours.anneeUniversitaire == _annee,
    );
    if (doublon) {
      setState(() => _erreur = 'Ce parcours existe déjà pour $_annee.');
      return;
    }
    setState(() {
      _erreur = null;
      _enCours = true;
    });
    try {
      await ref
          .read(parcoursRepositoryProvider)
          .creer(maquetteId: _maquetteId, anneeUniversitaire: _annee);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _enCours = false;
          _erreur = 'Impossible de créer le parcours : $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final schema = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.s20,
          AppSpacing.s24,
          AppSpacing.s20,
          AppSpacing.s20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Nouveau parcours', style: texte.titleLarge),
              const SizedBox(height: AppSpacing.s16),
              Text('Filière', style: texte.titleMedium),
              const SizedBox(height: AppSpacing.s4),
              Text('L1 IRT', style: texte.bodyLarge),
              Text(
                'Seule la L1 IRT est disponible pendant la bêta',
                style: texte.bodyMedium?.copyWith(
                  color: schema.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              Text('Année universitaire', style: texte.titleMedium),
              const SizedBox(height: AppSpacing.s8),
              SelecteurAnnee(
                annee: _annee,
                onChanged: (a) => setState(() {
                  _annee = a;
                  _erreur = null;
                }),
              ),
              if (_erreur != null) ...[
                const SizedBox(height: AppSpacing.s8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _erreur!,
                    style: texte.bodyMedium?.copyWith(
                      color: AppColors.of(context).nvText,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.s16),
              FilledButton(
                onPressed: _enCours ? null : _creer,
                child: const Text('Créer le parcours'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
