import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/app.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/parcours.dart';
import 'package:notes_lmd_esgis/features/dashboard/credit_ring.dart';

import '../helpers.dart';
import 'faux_repositories.dart';
import 'outils_ecrans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FauxNotesRepository notes;

  setUpAll(chargerPolices);

  Future<void> defilerVers(WidgetTester tester, Finder cible) async {
    await tester.scrollUntilVisible(
      cible,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
  }

  Future<void> lancer(
    WidgetTester tester, {
    Size taille = const Size(360, 800),
    Map<String, NoteEcu>? initiales,
  }) async {
    definirEcran(tester, taille);
    notes = FauxNotesRepository();
    if (initiales != null) notes.parParcours[1] = Map.of(initiales);
    await tester.pumpWidget(
      portee(
        parcours: FauxParcoursRepository(
          actif: const Parcours(
            id: 1,
            maquetteId: 'l1_irt',
            anneeUniversitaire: '2024-2025',
          ),
        ),
        notes: notes,
        child: const NotesLmdApp(),
      ),
    );
    await stabiliser(tester);
  }

  group('tableau de bord', () {
    testWidgets('état vide : 0 sur 30, UE à compléter, premières notes', (
      tester,
    ) async {
      final poignee = tester.ensureSemantics();
      await lancer(tester);

      expect(find.text('L1 IRT · 2024-2025'), findsOneWidget);
      expect(find.text('Semestre 1'), findsOneWidget);
      expect(find.text('Semestre 2'), findsOneWidget);
      expect(find.text('0 crédit acquis'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          '0 crédit acquis sur 30. 0 crédit non validé, 30 crédits à compléter.',
        ),
        findsOneWidget,
      );
      expect(find.text('Saisir mes premières notes'), findsOneWidget);
      expect(find.textContaining('Composition à confirmer'), findsNothing);
      expect(find.textContaining('Encore 6 UE incomplètes.'), findsOneWidget);

      await defilerVers(tester, find.text('Langages de programmation'));
      expect(find.text('À compléter'), findsWidgets);
      expect(find.textContaining('Aucune note saisie'), findsWidgets);
      await fermer(tester);
      poignee.dispose();
    });

    testWidgets('S2 : UE et saisie conservées, avec le bandeau', (
      tester,
    ) async {
      await lancer(tester);
      await tester.tap(find.text('Semestre 2'));
      await stabiliser(tester);

      expect(find.textContaining('Composition à confirmer'), findsOneWidget);
      await defilerVers(tester, find.text('Analyse informatique'));
      expect(find.text('Analyse informatique'), findsOneWidget);
      expect(find.textContaining('Pas encore d\'UE'), findsNothing);

      await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
      await stabiliser(tester);
      await tester.tap(find.text('Saisir mes premières notes'));
      await stabiliser(tester);
      expect(find.text('Saisie des notes · S2'), findsOneWidget);
      expect(find.byKey(const ValueKey('s2_web_html_cc')), findsOneWidget);
      await fermer(tester);
    });

    testWidgets('données du brief : crédits, causes et statuts', (
      tester,
    ) async {
      final poignee = tester.ensureSemantics();
      await lancer(tester, initiales: notesExemple());

      expect(find.text('8 crédits acquis'), findsOneWidget);
      expect(find.text('12 non validés\n10 à compléter'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          '8 crédits acquis sur 30. 12 crédits non validés, '
          '10 crédits à compléter.',
        ),
        findsOneWidget,
      );
      expect(find.text('Saisir mes notes'), findsOneWidget);
      expect(find.textContaining('Encore 2 UE incomplètes.'), findsOneWidget);

      await defilerVers(
        tester,
        find.text('Structures de données : 6,60 < 7 (note éliminatoire)'),
      );
      await defilerVers(
        tester,
        find.text('Moyenne 8,90 < 10 (moyenne insuffisante)'),
      );
      await defilerVers(tester, find.textContaining('1 ECU sur 2 à compléter'));
      await fermer(tester);
      poignee.dispose();
    });

    testWidgets('UE à revoir d\'abord, puis validées, puis à compléter', (
      tester,
    ) async {
      await lancer(
        tester,
        taille: const Size(360, 2000),
        initiales: notesExemple(),
      );
      double y(String ue) => tester.getTopLeft(find.text(ue)).dy;

      final nv = y('Algorithmique et structures de données');
      final nv2 = y('Électronique et informatique');
      final v = y('Algèbre');
      final v2 = y('Langages de programmation');
      final inc = y('Analyse : études des réels et calcul intégral');
      final inc2 = y('Langue et communication');
      expect(nv, lessThan(nv2));
      expect(nv2, lessThan(v));
      expect(v, lessThan(v2));
      expect(v2, lessThan(inc));
      expect(inc, lessThan(inc2));
      await fermer(tester);
    });

    testWidgets('UE validée : icône, texte et moyenne', (tester) async {
      await lancer(tester, initiales: notesExemple());
      await defilerVers(tester, find.text('Langages de programmation'));
      expect(find.text('V'), findsWidgets);
      expect(find.byIcon(Icons.check_circle), findsWidgets);
      expect(find.text('4 crédits · Moyenne 13,00'), findsOneWidget);
      await fermer(tester);
    });

    testWidgets('la moyenne n\'apparaît que si toutes les UE sont complètes', (
      tester,
    ) async {
      final complet = notesExemple();
      for (final id in [
        's1_analyse_reels',
        's1_analyse_fonctions',
        's1_analyse_integral',
        's1_langue_anglais',
      ]) {
        complet[id] = NoteEcu(ecuId: id, cc: s('12'), et: s('12'));
      }
      await lancer(tester, initiales: complet);
      expect(find.textContaining('disponible quand'), findsNothing);
      await defilerVers(tester, find.text('Moyenne du semestre'));
      expect(find.text('Indicative, non officielle'), findsOneWidget);
      await fermer(tester);
    });
  });

  group('détail d\'une UE', () {
    Future<void> ouvrir(WidgetTester tester, String ue) async {
      await defilerVers(tester, find.text(ue));
      await tester.tap(find.text(ue));
      await stabiliser(tester);
    }

    testWidgets('NV éliminatoire : conditions et accès au simulateur', (
      tester,
    ) async {
      await lancer(tester, initiales: notesExemple());
      await ouvrir(tester, 'Algorithmique et structures de données');

      expect(find.text('Détail de l\'UE'), findsOneWidget);
      expect(find.text('UE · 6 crédits · Semestre 1'), findsOneWidget);
      expect(find.text('NV · Non validée'), findsOneWidget);
      expect(find.text('11,20'), findsOneWidget);
      expect(find.text('0 / 6'), findsOneWidget);
      expect(find.text('Pourquoi elle n\'est pas validée'), findsOneWidget);
      expect(
        find.textContaining('Votre moyenne atteint 11,20'),
        findsOneWidget,
      );
      expect(find.text('Moyenne de l\'UE au moins 10'), findsOneWidget);
      expect(find.text('Remplie'), findsOneWidget);
      expect(find.text('Aucun ECU sous 7'), findsOneWidget);
      expect(
        find.text('Non remplie — Structures de données : 6,60'),
        findsOneWidget,
      );
      expect(find.text('Quelle note me faut-il ?'), findsOneWidget);

      await tester.tap(find.text('Quelle note me faut-il ?'));
      await stabiliser(tester);
      expect(find.text('Note visée'), findsOneWidget);
      await fermer(tester);
    });

    testWidgets('V : pas de simulateur, crédits acquis', (tester) async {
      await lancer(tester, initiales: notesExemple());
      await ouvrir(tester, 'Langages de programmation');
      expect(find.text('V · Validée'), findsOneWidget);
      expect(find.text('4 / 4'), findsOneWidget);
      expect(find.text('Pourquoi elle est validée'), findsOneWidget);
      expect(find.text('Quelle note me faut-il ?'), findsNothing);
      await fermer(tester);
    });

    testWidgets('à compléter : pas de fausse cause', (tester) async {
      await lancer(tester, initiales: notesExemple());
      await ouvrir(tester, 'Langue et communication');
      expect(find.text('À compléter'), findsOneWidget);
      expect(find.text('Ce qu\'il reste à saisir'), findsOneWidget);
      expect(find.text('Moyenne de l\'UE au moins 10'), findsNothing);
      expect(find.text('Quelle note me faut-il ?'), findsNothing);
      await fermer(tester);
    });

    testWidgets('crayon → saisie de l\'UE ; retour mis à jour', (tester) async {
      await lancer(tester);
      await ouvrir(tester, 'Langages de programmation');
      await tester.tap(find.byTooltip('Saisir les notes'));
      await stabiliser(tester);

      Finder champ(String cle) => find.descendant(
        of: find.byKey(ValueKey(cle)),
        matching: find.byType(TextField),
      );
      await tester.enterText(champ('s1_langages_bureautique_cc'), '14');
      await tester.enterText(champ('s1_langages_bureautique_et'), '15');
      await tester.enterText(champ('s1_langages_c_cc'), '12');
      await tester.enterText(champ('s1_langages_c_et'), '11');
      await stabiliser(tester);

      await tester.tap(find.byTooltip('Retour'));
      await stabiliser(tester);
      expect(find.text('V · Validée'), findsOneWidget);
      expect(find.text('13,00'), findsOneWidget);
      expect(find.text('4 / 4'), findsOneWidget);
      await fermer(tester);
    });
  });

  group('navigation', () {
    testWidgets('Saisie ouvre le semestre sélectionné, sans barre du bas', (
      tester,
    ) async {
      await lancer(tester);
      await tester.tap(find.text('Semestre 2'));
      await stabiliser(tester);
      await tester.tap(find.text('Saisie'));
      await stabiliser(tester);
      expect(find.text('Saisie des notes · S2'), findsOneWidget);
      expect(find.text('Comprendre'), findsNothing);
      await fermer(tester);
    });

    testWidgets('Comprendre : par l\'onglet et par l\'icône d\'aide', (
      tester,
    ) async {
      await lancer(tester);
      await tester.tap(find.byTooltip('Comprendre le LMD'));
      await stabiliser(tester);
      expect(find.text('Le LMD en 6 notions'), findsOneWidget);

      await tester.tap(find.text('Semestre'));
      await stabiliser(tester);
      expect(find.text('Le LMD en 6 notions'), findsNothing);

      await tester.tap(find.text('Comprendre'));
      await stabiliser(tester);
      expect(find.text('Le LMD en 6 notions'), findsOneWidget);
      await fermer(tester);
    });

    testWidgets('la puce parcours ouvre Mes parcours', (tester) async {
      await lancer(tester);
      await tester.tap(find.text('L1 IRT · 2024-2025'));
      await stabiliser(tester);
      expect(find.text('Mes parcours'), findsOneWidget);
      await fermer(tester);
    });

    testWidgets('interface en français : bouton Retour', (tester) async {
      await lancer(tester);
      await tester.tap(find.text('Saisie'));
      await stabiliser(tester);
      expect(find.byTooltip('Retour'), findsOneWidget);
      await fermer(tester);
    });
  });

  group('grand écran', () {
    testWidgets('deux colonnes à 1280 px, sans barre du bas', (tester) async {
      await lancer(
        tester,
        taille: const Size(1280, 800),
        initiales: notesExemple(),
      );
      expect(find.text('Saisie'), findsNothing);
      expect(find.text('Notes LMD'), findsOneWidget);
      expect(find.text('Bêta'), findsOneWidget);
      expect(find.text('Note visée'), findsOneWidget);
      expect(find.text('Saisie des notes · Semestre 1'), findsOneWidget);
      expect(find.text('Crédits acquis : 8 / 30'), findsOneWidget);
      expect(find.byType(CreditRing), findsOneWidget);

      // À 1280 px, le tableau tient sans défilement ni pastille coupée.
      final horizontal = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byWidgetPredicate(
                (w) =>
                    w is SingleChildScrollView &&
                    w.scrollDirection == Axis.horizontal,
              ),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(horizontal.position.maxScrollExtent, 0);

      // La saisie est à droite de l'anneau.
      expect(
        tester.getTopLeft(find.text('Saisie des notes · Semestre 1')).dx,
        greaterThan(tester.getTopRight(find.byType(CreditRing)).dx),
      );
      await fermer(tester);
    });

    testWidgets('changer de semestre change le tableau ; thème sombre', (
      tester,
    ) async {
      await lancer(tester, taille: const Size(1024, 800));
      await tester.tap(find.text('Semestre 2'));
      await stabiliser(tester);
      expect(find.text('Saisie des notes · Semestre 2'), findsOneWidget);
      expect(find.byKey(const ValueKey('s2_web_html_cc')), findsOneWidget);

      await tester.tap(find.byTooltip('Passer en thème sombre'));
      await stabiliser(tester);
      expect(find.byTooltip('Passer en thème clair'), findsOneWidget);
      await fermer(tester);
    });

    testWidgets('un seul mode de mise en page sous 1024 px', (tester) async {
      await lancer(tester, taille: const Size(1023, 800));
      expect(find.text('Saisie'), findsOneWidget);
      await fermer(tester);
    });
  });

  testWidgets('accessibilité : texte ×1,5 à 360 dp, sans débordement', (
    tester,
  ) async {
    definirEcran(tester, const Size(360, 800));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    notes = FauxNotesRepository()..parParcours[1] = notesExemple();
    await tester.pumpWidget(
      portee(
        parcours: FauxParcoursRepository(
          actif: const Parcours(
            id: 1,
            maquetteId: 'l1_irt',
            anneeUniversitaire: '2024-2025',
          ),
        ),
        notes: notes,
        child: const NotesLmdApp(),
      ),
    );
    await stabiliser(tester);
    expect(tester.takeException(), isNull);

    await defilerVers(
      tester,
      find.text('Algorithmique et structures de données'),
    );
    await tester.tap(find.text('Algorithmique et structures de données'));
    await stabiliser(tester);
    expect(tester.takeException(), isNull);
    await fermer(tester);
  });
}
