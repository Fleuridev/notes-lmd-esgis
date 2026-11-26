import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/saisie_note.dart';
import '../../domain/models/resultats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import 'etat_saisie.dart';

/// Digits line up from one row to the next.
const chiffresAlignes = [FontFeature.tabularFigures()];

/// Cellule de note : vide, remplie, active, absente ou en erreur. The error
/// message itself is shown under the table row.
class GradeCell extends StatelessWidget {
  const GradeCell({
    super.key,
    required this.controleur,
    required this.libelle,
    required this.indication,
    this.surSuivant,
  });

  final ControleurCellule controleur;

  /// Ex. « Structures de données, ET ».
  final String libelle;

  /// « CC » ou « ET ».
  final String indication;
  final VoidCallback? surSuivant;

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: Listenable.merge([controleur, controleur.focus]),
      builder: (context, _) {
        final absent = controleur.absent;
        final erreur = controleur.erreur;
        final enErreur = erreur != null;
        final actif = controleur.focus.hasFocus;

        final OutlineInputBorder? bordureErreur = enErreur
            ? OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.cellule),
                borderSide: BorderSide(color: couleurs.nvText, width: 2),
              )
            : null;

        return Semantics(
          label: switch ((absent, erreur)) {
            (true, _) => '$libelle, absent',
            (_, final String message) => '$libelle, erreur : $message',
            _ => libelle,
          },
          child: TextField(
            controller: controleur.texte,
            focusNode: controleur.focus,
            readOnly: absent,
            textAlign: TextAlign.center,
            textInputAction: TextInputAction.next,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.,aAbBsS]')),
              LengthLimitingTextInputFormatter(5),
            ],
            style: texte.bodyLarge?.copyWith(
              fontWeight: absent ? FontWeight.w800 : FontWeight.w600,
              fontFeatures: chiffresAlignes,
              color: absent
                  ? couleurs.incText
                  : enErreur
                  ? couleurs.nvText
                  : schema.onSurface,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: indication,
              constraints: const BoxConstraints(
                minHeight: AppSizes.celluleNote,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 2,
                vertical: 13,
              ),
              fillColor: absent
                  ? couleurs.incBg
                  : enErreur
                  ? couleurs.nvBg
                  : actif
                  ? couleurs.fondChampActif
                  : couleurs.inputFill,
              enabledBorder: bordureErreur,
              focusedBorder: bordureErreur,
            ),
            onChanged: controleur.texteModifie,
            onSubmitted: surSuivant == null ? null : (_) => surSuivant!(),
          ),
        );
      },
    );
  }
}

/// Moyenne d'un ECU. A failing average also gets a warning icon: the status is
/// never conveyed by colour alone.
class CelluleMoyenne extends StatelessWidget {
  const CelluleMoyenne({
    super.key,
    required this.resultat,
    this.alignement = Alignment.centerRight,
  });

  final ResultatEcu resultat;
  final Alignment alignement;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.titleSmall?.copyWith(fontFeatures: chiffresAlignes);
    final moyenne = resultat.moyenne;
    if (moyenne == null) {
      return Align(
        alignment: alignement,
        child: Text(
          '—',
          style: style?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    final valeur = formaterNote(moyenne);
    if (!resultat.estEliminatoire) {
      return Align(
        alignment: alignement,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(valeur, style: style),
        ),
      );
    }
    final couleur = AppColors.of(context).nvText;
    return Semantics(
      label: '$valeur, note éliminatoire',
      excludeSemantics: true,
      child: Align(
        alignment: alignement,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_amber_rounded, size: 15, color: couleur),
              const SizedBox(width: 2),
              Text(valeur, style: style?.copyWith(color: couleur)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Message d'erreur annoncé par les lecteurs d'écran.
class MessageErreurCellule extends StatelessWidget {
  const MessageErreurCellule(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).nvText),
      ),
    );
  }
}
