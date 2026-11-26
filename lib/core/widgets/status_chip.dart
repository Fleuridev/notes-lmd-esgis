import 'package:flutter/material.dart';

import '../../domain/models/resultats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import 'pointilles.dart';

/// Icon + text + colour: a status is never conveyed by colour alone.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.icone,
    required this.texte,
    required this.couleurTexte,
    required this.couleurFond,
  });

  final Widget icone;
  final String texte;
  final Color couleurTexte;
  final Color couleurFond;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: couleurFond,
        borderRadius: BorderRadius.circular(AppRadius.bandeau),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icone,
          const SizedBox(width: AppSpacing.s4),
          Flexible(
            child: Text(
              texte,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: couleurTexte,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastille du statut d'une UE : « V », « NV », « À compléter », ou leur forme
/// [longue] quand la place ne manque pas.
class StatusChipUe extends StatelessWidget {
  const StatusChipUe(this.statut, {super.key, this.longue = false});

  final StatutUe statut;
  final bool longue;

  @override
  Widget build(BuildContext context) {
    final paire = AppColors.of(context).pour(statut);
    final (Widget icone, String texte) = switch (statut) {
      StatutUe.validee => (
        Icon(Icons.check_circle, size: 16, color: paire.texte),
        longue ? 'V · Validée' : 'V',
      ),
      StatutUe.nonValidee => (
        Icon(Icons.cancel, size: 16, color: paire.texte),
        longue ? 'NV · Non validée' : 'NV',
      ),
      StatutUe.incomplete => (
        CerclePointille(couleur: paire.texte),
        'À compléter',
      ),
    };
    return StatusChip(
      icone: icone,
      texte: texte,
      couleurTexte: paire.texte,
      couleurFond: paire.fond,
    );
  }
}

/// Pastille de l'état d'un ECU.
class StatusChipEcu extends StatelessWidget {
  const StatusChipEcu(this.resultat, {super.key});

  final ResultatEcu resultat;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    if (resultat.estEliminatoire) {
      return StatusChip(
        icone: Icon(Icons.warning_amber_rounded, size: 16, color: c.nvText),
        texte: 'Éliminatoire',
        couleurTexte: c.nvText,
        couleurFond: c.nvBg,
      );
    }
    return switch (resultat.statut) {
      StatutEcu.nonSaisi => StatusChip(
        icone: CerclePointille(couleur: c.incText),
        texte: 'Non saisi',
        couleurTexte: c.incText,
        couleurFond: c.incBg,
      ),
      StatutEcu.enAttente => StatusChip(
        icone: Icon(Icons.schedule, size: 16, color: c.attText),
        texte: 'En attente',
        couleurTexte: c.attText,
        couleurFond: c.attBg,
      ),
      StatutEcu.complet => StatusChip(
        icone: Icon(Icons.check, size: 16, color: c.vText),
        texte: 'Complet',
        couleurTexte: c.vText,
        couleurFond: c.vBg,
      ),
    };
  }
}

/// Bandeaux d'information.
class InfoBanner extends StatelessWidget {
  const InfoBanner._({
    required this.icone,
    required this.message,
    required this.titre,
    required this.fond,
    required this.couleur,
  });

  /// Attention : fond ambre, triangle.
  factory InfoBanner.attention(
    BuildContext context, {
    String? titre,
    required String message,
  }) {
    final c = AppColors.of(context);
    return InfoBanner._(
      icone: Icons.warning_amber_rounded,
      titre: titre,
      message: message,
      fond: c.attBg,
      couleur: c.attText,
    );
  }

  /// Info neutre.
  factory InfoBanner.info(
    BuildContext context, {
    String? titre,
    required String message,
    IconData icone = Icons.info_outline,
  }) {
    final s = Theme.of(context).colorScheme;
    return InfoBanner._(
      icone: icone,
      titre: titre,
      message: message,
      fond: s.surfaceContainer,
      couleur: s.onSurface,
    );
  }

  /// Explication d'un NV.
  factory InfoBanner.explicationNv(
    BuildContext context, {
    String? titre,
    required String message,
  }) {
    final c = AppColors.of(context);
    return InfoBanner._(
      icone: Icons.warning_amber_rounded,
      titre: titre,
      message: message,
      fond: c.nvBg,
      couleur: c.nvText,
    );
  }

  final IconData icone;
  final String? titre;
  final String message;
  final Color fond;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(color: couleur);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(AppRadius.bandeau),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 22, color: couleur),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (titre != null)
                    TextSpan(
                      text: '$titre — ',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  TextSpan(text: message),
                ],
              ),
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}
