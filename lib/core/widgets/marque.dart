import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';

/// Logo ESGIS, toujours sur une plaque blanche, y compris en thème sombre.
class LogoEsgis extends StatelessWidget {
  const LogoEsgis({super.key, this.hauteur = AppSizes.logoMobile});

  final double hauteur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        // onMarque is white in both themes, as the plate must be.
        color: AppColors.of(context).onMarque,
        borderRadius: BorderRadius.circular(AppRadius.plaqueLogo),
      ),
      child: Image.asset(
        'assets/images/logo_esgis.png',
        height: hauteur,
        semanticLabel: 'Logo ESGIS',
      ),
    );
  }
}

class BadgeBeta extends StatelessWidget {
  const BadgeBeta({super.key});

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      decoration: BoxDecoration(
        color: couleurs.accent,
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Text(
        'Bêta',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: couleurs.onAccent,
        ),
      ),
    );
  }
}
