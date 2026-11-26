import 'dart:math';

import 'package:flutter/material.dart';

/// Rounded dashed outline: Flutter has no built-in dashed border.
class BordurePointillee extends StatelessWidget {
  const BordurePointillee({
    super.key,
    required this.couleur,
    required this.rayon,
    this.epaisseur = 1.5,
    required this.child,
  });

  final Color couleur;
  final double rayon;
  final double epaisseur;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PeintreBordure(couleur, rayon, epaisseur),
    child: child,
  );
}

class _PeintreBordure extends CustomPainter {
  const _PeintreBordure(this.couleur, this.rayon, this.epaisseur);

  final Color couleur;
  final double rayon;
  final double epaisseur;

  @override
  void paint(Canvas canvas, Size size) {
    final moitie = epaisseur / 2;
    final contour = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            moitie,
            moitie,
            size.width - epaisseur,
            size.height - epaisseur,
          ),
          Radius.circular(rayon),
        ),
      );
    final pinceau = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur;
    const trait = 5.0;
    const espace = 4.0;
    for (final segment in contour.computeMetrics()) {
      for (var d = 0.0; d < segment.length; d += trait + espace) {
        canvas.drawPath(segment.extractPath(d, d + trait), pinceau);
      }
    }
  }

  @override
  bool shouldRepaint(_PeintreBordure old) =>
      old.couleur != couleur ||
      old.rayon != rayon ||
      old.epaisseur != epaisseur;
}

/// Icône « cercle en pointillés » du statut Incomplète.
class CerclePointille extends StatelessWidget {
  const CerclePointille({super.key, required this.couleur, this.taille = 16});

  final Color couleur;
  final double taille;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(taille), painter: _PeintreCercle(couleur));
}

class _PeintreCercle extends CustomPainter {
  const _PeintreCercle(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    const segments = 8;
    final epaisseur = size.width / 8;
    final cadre = (Offset.zero & size).deflate(epaisseur);
    final pinceau = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur;
    const pas = 2 * pi / segments;
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(cadre, i * pas, pas * 0.6, false, pinceau);
    }
  }

  @override
  bool shouldRepaint(_PeintreCercle old) => old.couleur != couleur;
}
