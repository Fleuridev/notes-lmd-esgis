import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/saisie_note.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/providers.dart';
import '../../domain/models/resultats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../detail_ue/explications.dart';

/// Carte d'une UE dans la liste du semestre.
class UeCard extends ConsumerWidget {
  const UeCard({super.key, required this.resultat, required this.onTap});

  final ResultatUe resultat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = resultat;
    final regles = ref.watch(moteurCalculProvider).regles;
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    final incompletude = ligneIncompletude(r);
    final detail = [
      libelleCredits(r.ue.credits),
      if (r.moyenne != null) 'Moyenne ${formaterNote(r.moyenne!)}',
      ?incompletude,
    ].join(' · ');

    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: semantiqueUe(r, regles),
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16,
              vertical: 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(r.ue.intitule, style: texte.titleSmall),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    StatusChipUe(r.statut),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: texte.bodyMedium?.copyWith(
                    color: schema.onSurfaceVariant,
                  ),
                ),
                for (final cause in causesCourtes(r, regles)) ...[
                  const SizedBox(height: AppSpacing.s8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: couleurs.nvText,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          cause,
                          style: texte.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: couleurs.nvText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
