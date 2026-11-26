import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/models/resultats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../detail_ue/explications.dart';

/// Anneau seul : piste + arc or, départ à 12 h, sens horaire.
class AnneauCredits extends StatelessWidget {
  const AnneauCredits({
    super.key,
    required this.acquis,
    required this.total,
    required this.piste,
    this.taille = 112,
    this.epaisseur = 12,
    this.child,
  });

  final int acquis;
  final int total;
  final Color piste;
  final double taille;
  final double epaisseur;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: taille,
      child: CustomPaint(
        painter: _PeintreAnneau(
          proportion: total == 0 ? 0 : acquis / total,
          epaisseur: epaisseur,
          piste: piste,
          arc: AppColors.of(context).accent,
        ),
        child: child,
      ),
    );
  }
}

class _PeintreAnneau extends CustomPainter {
  const _PeintreAnneau({
    required this.proportion,
    required this.epaisseur,
    required this.piste,
    required this.arc,
  });

  final double proportion;
  final double epaisseur;
  final Color piste;
  final Color arc;

  @override
  void paint(Canvas canvas, Size size) {
    final cadre = (Offset.zero & size).deflate(epaisseur / 2);
    final pinceau = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur
      ..strokeCap = StrokeCap.butt;
    canvas.drawCircle(cadre.center, cadre.width / 2, pinceau..color = piste);
    canvas.drawArc(
      cadre,
      -pi / 2,
      2 * pi * proportion,
      false,
      pinceau..color = arc,
    );
  }

  @override
  bool shouldRepaint(_PeintreAnneau old) =>
      old.proportion != proportion ||
      old.epaisseur != epaisseur ||
      old.piste != piste ||
      old.arc != arc;
}

/// Synthèse des crédits du semestre, à poser sur le rouge de l'en-tête.
class CreditRing extends StatelessWidget {
  const CreditRing({super.key, required this.resultat});

  final ResultatSemestre resultat;

  int _creditsAvecStatut(StatutUe statut) => resultat.resultatsUe
      .where((r) => r.statut == statut)
      .fold(0, (total, r) => total + r.ue.credits);

  @override
  Widget build(BuildContext context) {
    final blanc = AppColors.of(context).onMarque;
    final texte = Theme.of(context).textTheme;
    final acquis = resultat.creditsAcquis;
    final total = resultat.creditsTotal;
    final nonValides = _creditsAvecStatut(StatutUe.nonValidee);
    final aCompleter = _creditsAvecStatut(StatutUe.incomplete);
    final libelleNonValides =
        '${libelleCredits(nonValides)} non '
        '${nonValides > 1 ? 'validés' : 'validé'}';

    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          '${libelleCredits(acquis)} acquis sur $total. '
          '$libelleNonValides, ${libelleCredits(aCompleter)} à compléter.',
      child: Row(
        children: [
          AnneauCredits(
            acquis: acquis,
            total: total,
            piste: blanc.withValues(alpha: 0.25),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$acquis',
                      style: texte.displayMedium?.copyWith(color: blanc),
                    ),
                    Text(
                      'sur $total',
                      style: texte.bodyMedium?.copyWith(color: blanc),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${libelleCredits(acquis)} acquis',
                  style: texte.headlineSmall?.copyWith(color: blanc),
                ),
                const SizedBox(height: 6),
                Text(
                  '$nonValides non ${nonValides > 1 ? 'validés' : 'validé'}\n'
                  '$aCompleter à compléter',
                  style: texte.bodyMedium?.copyWith(color: blanc),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
