import 'package:flutter/material.dart';

import '../../core/widgets/status_chip.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';

/// « Comprendre le LMD » : explication statique des règles (DESIGN.md §6.6).
class ComprendrePage extends StatefulWidget {
  const ComprendrePage({super.key, this.afficherRetour = false});

  final bool afficherRetour;

  @override
  State<ComprendrePage> createState() => _ComprendrePageState();
}

class _ComprendrePageState extends State<ComprendrePage> {
  static const _titres = [
    'UE et ECU',
    'Les moyennes',
    'Valider une UE',
    'Les crédits',
    'La capitalisation',
    'Le rattrapage',
  ];

  final _cles = [for (final _ in _titres) GlobalKey()];

  void _allerA(int i) {
    final contexte = _cles[i].currentContext;
    if (contexte == null) return;
    Scrollable.ensureVisible(
      contexte,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final schema = Theme.of(context).colorScheme;
    final contenus = <List<Widget>>[
      [
        const _Paragraphe(
          'Une UE (unité d\'enseignement) regroupe plusieurs ECU (éléments '
          'constitutifs). C\'est l\'UE qui rapporte des crédits, pas l\'ECU.',
        ),
        const _SchemaUe(),
      ],
      [
        const _Paragraphe('Moyenne d\'un ECU = 0,4 × CC + 0,6 × ET.'),
        const _Paragraphe('Un CC ou un ET marqué absent (ABS) compte 0.'),
        const _Paragraphe(
          'Moyenne d\'une UE = moyenne de ses ECU, pondérée par leurs '
          'coefficients.',
        ),
        const _Paragraphe(
          'Chaque moyenne est arrondie à 2 décimales, le 5 vers le haut : '
          '16,025 devient 16,03.',
        ),
      ],
      [
        const _Paragraphe(
          'Une UE est validée (V) si les deux conditions sont '
          'remplies :',
        ),
        const _Paragraphe('• sa moyenne est d\'au moins 10 ;'),
        const _Paragraphe(
          '• aucun de ses ECU n\'a une moyenne sous 7, la note éliminatoire. '
          'Un 7,00 est accepté.',
        ),
        InfoBanner.explicationNv(
          context,
          titre: 'NV avec une moyenne de 11,20 : c\'est possible',
          message:
              'avec un ECU à 15,80 et un autre à 6,60, la moyenne dépasse 10, '
              'mais le 6,60 bloque l\'UE.',
        ),
      ],
      [
        const _Paragraphe(
          'Une UE validée rapporte tous ses crédits, une UE non validée n\'en '
          'rapporte aucun. Chaque semestre compte 30 crédits.',
        ),
        const _Paragraphe(
          'Il n\'y a pas de compensation entre UE : une très bonne UE ne '
          'rattrape pas une UE non validée.',
        ),
        const _Paragraphe(
          'La moyenne du semestre est indicative et non officielle : elle '
          'n\'intervient dans aucune validation.',
        ),
      ],
      [
        const _Paragraphe(
          'Une UE validée est capitalisée : ses crédits restent définitivement '
          'acquis.',
        ),
      ],
      [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
            decoration: BoxDecoration(
              border: Border.all(color: schema.onSurfaceVariant),
              borderRadius: BorderRadius.circular(AppRadius.badge),
            ),
            child: Text('Bientôt disponible', style: texte.bodyMedium),
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        const _Paragraphe(
          'La règle du rattrapage reste à confirmer par l\'école. En attendant, '
          'l\'application n\'en tient pas compte dans ses calculs.',
        ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.afficherRetour,
        title: const Text('Le LMD en 6 notions'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          // Not a lazy list: the summary chips must reach any card.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.margeMobile),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.s8,
                  children: [
                    for (final (i, titre) in _titres.indexed)
                      ActionChip(
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        backgroundColor: schema.surface,
                        side: BorderSide(color: schema.outline),
                        label: Text(titre, style: texte.bodyMedium),
                        onPressed: () => _allerA(i),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                for (final (i, titre) in _titres.indexed)
                  Padding(
                    key: _cles[i],
                    padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                    child: _CarteNotion(
                      numero: i + 1,
                      titre: titre,
                      children: contenus[i],
                    ),
                  ),
                Text(
                  'Les résultats affichés sont indicatifs. En cas de doute, le '
                  'relevé officiel de l\'ESGIS fait foi.',
                  style: texte.bodyMedium?.copyWith(
                    color: schema.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Paragraphe extends StatelessWidget {
  const _Paragraphe(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s8),
    child: Text(texte, style: Theme.of(context).textTheme.bodyLarge),
  );
}

class _CarteNotion extends StatelessWidget {
  const _CarteNotion({
    required this.numero,
    required this.titre,
    required this.children,
  });

  final int numero;
  final String titre;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: schema.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$numero',
                    style: texte.labelLarge?.copyWith(
                      color: schema.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(titre, style: texte.titleMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Schéma : un bloc or (l'UE) contenant deux cartes blanches (ses ECU).
class _SchemaUe extends StatelessWidget {
  const _SchemaUe();

  @override
  Widget build(BuildContext context) {
    final couleurs = AppColors.of(context);
    final schema = Theme.of(context).colorScheme;
    final texte = Theme.of(context).textTheme;
    Widget carteEcu(String titre) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: schema.surface,
        borderRadius: BorderRadius.circular(AppRadius.cellule),
      ),
      child: Text(titre, style: texte.bodyMedium),
    );
    return Semantics(
      label:
          'Exemple : l\'UE Algorithmique et structures de données, 6 crédits, '
          'contient deux ECU, Algorithmique de base et Structures de données.',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: couleurs.accent,
          borderRadius: BorderRadius.circular(AppRadius.bandeau),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'UE · Algorithmique et structures de données · 6 crédits',
              style: texte.labelLarge?.copyWith(
                color: couleurs.onAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            carteEcu('ECU · Algorithmique de base · coef 3'),
            const SizedBox(height: AppSpacing.s8),
            carteEcu('ECU · Structures de données · coef 3'),
          ],
        ),
      ),
    );
  }
}
