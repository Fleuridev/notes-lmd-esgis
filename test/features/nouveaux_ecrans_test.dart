import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/app.dart';
import 'package:notes_lmd_esgis/core/annee_universitaire.dart';
import 'package:notes_lmd_esgis/data/maquettes/maquette_loader.dart';
import 'package:notes_lmd_esgis/domain/models/maquette.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/parcours.dart';
import 'package:notes_lmd_esgis/features/comprendre/comprendre_page.dart';
import 'package:notes_lmd_esgis/features/simulateur/simulateur_page.dart';
import 'package:notes_lmd_esgis/theme/app_theme.dart';

import '../helpers.dart';
import 'faux_repositories.dart';
import 'outils_ecrans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Maquette maquette;
  late FauxNotesRepository notes;
  late FauxParcoursRepository parcours;

  setUpAll(() async {
    maquette = await chargerMaquette('l1_irt', bundle: FichierBundle());
    await chargerPolices();
  });

  const p1 = Parcours(
    id: 1,
    maquetteId: 'l1_irt',
    anneeUniversitaire: '2025-2026',
  );

  Future<void> lancerApp(
    WidgetTester tester, {
    Parcours? actif,
    Map<String, NoteEcu>? initiales,
  }) async {
    definirEcran(tester, const Size(360, 800));
    parcours = FauxParcoursRepository(actif: actif);
    notes = FauxNotesRepository();
    if (initiales != null) notes.parParcours[1] = Map.of(initiales);
    await tester.pumpWidget(
      portee(parcours: parcours, notes: notes, child: const NotesLmdApp()),
    );
    await stabiliser(tester);
  }

  Future<void> lancerPage(
    WidgetTester tester,
    Widget page, {
    Map<String, NoteEcu>? initiales,
    Brightness luminosite = Brightness.light,
  }) async {
    definirEcran(tester, const Size(360, 800));
    parcours = FauxParcoursRepository(actif: p1);
    notes = FauxNotesRepository();
    if (initiales != null) notes.parParcours[1] = Map.of(initiales);
    await tester.pumpWidget(
      portee(
        parcours: parcours,
        notes: notes,
        child: MaterialApp(theme: construireTheme(luminosite), home: page),
      ),
    );
    await stabiliser(tester);
  }

  group('onboarding', () {
    testWidgets('deux étapes, puis le tableau de bord', (tester) async {
      await lancerApp(tester);

      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('Notes LMD'), findsOneWidget);
      expect(find.text('Bêta'), findsOneWidget);
      expect(find.bySemanticsLabel('Logo ESGIS'), findsOneWidget);
      expect(find.text('Vos notes LMD, enfin lisibles.'), findsOneWidget);
      expect(find.text('L1 IRT'), findsOneWidget);
      expect(
        find.text('Autres filières — Bientôt disponibles'),
        findsOneWidget,
      );
      expect(find.textContaining('Hors ligne, sans compte'), findsOneWidget);

      await tester.tap(find.text('Continuer'));
      await stabiliser(tester);
      expect(find.text('2 / 2'), findsOneWidget);
      expect(
        find.text('Trois réponses, en quelques secondes.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Retour'));
      await stabiliser(tester);
      expect(find.text('1 / 2'), findsOneWidget);
      await tester.tap(find.text('Continuer'));
      await stabiliser(tester);

      await tester.tap(find.text('Commencer'));
      await stabiliser(tester);
      final annee = anneeUniversitaireCourante(DateTime.now());
      expect(find.text('Unités d\'enseignement'), findsOneWidget);
      expect(find.text('L1 IRT · $annee'), findsOneWidget);
      expect(parcours.existants.single.anneeUniversitaire, annee);
      await fermer(tester);
    });

    testWidgets('l\'année choisie est celle du parcours créé', (tester) async {
      await lancerApp(tester);
      final annees = anneesUniversitairesProposees(DateTime.now());

      await tester.tap(find.byType(DropdownMenu<String>));
      await stabiliser(tester);
      await tester.tap(find.text(annees.first).last);
      await stabiliser(tester);

      await tester.tap(find.text('Continuer'));
      await stabiliser(tester);
      await tester.tap(find.text('Commencer'));
      await stabiliser(tester);
      expect(parcours.existants.single.anneeUniversitaire, annees.first);
      await fermer(tester);
    });
  });

  group('parcours', () {
    Future<void> ouvrir(WidgetTester tester) async {
      await tester.tap(find.text('L1 IRT · 2025-2026'));
      await stabiliser(tester);
    }

    testWidgets('liste, badge Actif et crédits calculés', (tester) async {
      await lancerApp(tester, actif: p1, initiales: notesExemple());
      await ouvrir(tester);
      expect(find.text('Mes parcours'), findsOneWidget);
      expect(find.text('Actif'), findsOneWidget);
      expect(
        find.text('S1 : 8 / 30 crédits · S2 : 0 / 30 crédits'),
        findsOneWidget,
      );
      await fermer(tester);
    });

    testWidgets('création : refuse un doublon, puis crée et active', (
      tester,
    ) async {
      final annee = anneeUniversitaireCourante(DateTime.now());
      final existant = Parcours(
        id: 1,
        maquetteId: 'l1_irt',
        anneeUniversitaire: annee,
      );
      await lancerApp(tester, actif: existant);
      await tester.tap(find.text('L1 IRT · $annee'));
      await stabiliser(tester);

      await tester.tap(find.text('Créer un autre parcours'));
      await stabiliser(tester);
      expect(
        find.text('Seule la L1 IRT est disponible pendant la bêta'),
        findsOneWidget,
      );

      await tester.tap(find.text('Créer le parcours'));
      await stabiliser(tester);
      expect(find.text('Ce parcours existe déjà pour $annee.'), findsOneWidget);
      expect(parcours.existants, hasLength(1));

      final autre = anneesUniversitairesProposees(DateTime.now()).first;
      await tester.tap(find.byType(DropdownMenu<String>));
      await stabiliser(tester);
      await tester.tap(find.text(autre).last);
      await stabiliser(tester);
      await tester.tap(find.text('Créer le parcours'));
      await stabiliser(tester);

      expect(parcours.existants, hasLength(2));
      expect(find.text('Unités d\'enseignement'), findsOneWidget);
      expect(find.text('L1 IRT · $autre'), findsOneWidget);
      await fermer(tester);
    });

    testWidgets('Ouvrir ce parcours change les notes affichées', (
      tester,
    ) async {
      definirEcran(tester, const Size(360, 800));
      const p2 = Parcours(
        id: 2,
        maquetteId: 'l1_irt',
        anneeUniversitaire: '2026-2027',
      );
      parcours = FauxParcoursRepository(actif: p1, autres: const [p2]);
      notes = FauxNotesRepository()..parParcours[1] = notesExemple();
      await tester.pumpWidget(
        portee(parcours: parcours, notes: notes, child: const NotesLmdApp()),
      );
      await stabiliser(tester);
      expect(find.text('Saisir mes notes'), findsOneWidget);

      await ouvrir(tester);
      await tester.tap(find.text('L1 IRT · 2026-2027'));
      await stabiliser(tester);
      await tester.tap(find.text('Ouvrir ce parcours'));
      await stabiliser(tester);

      expect(find.text('L1 IRT · 2026-2027'), findsOneWidget);
      expect(find.text('Saisir mes premières notes'), findsOneWidget);
      await fermer(tester);
    });
  });

  group('simulateur', () {
    Finder carte(String titre) =>
        find.ancestor(of: find.text(titre), matching: find.byType(Container));

    testWidgets('sans CC saisi : message clair', (tester) async {
      await lancerPage(tester, SimulateurPage(semestre: maquette.semestre(1)));
      expect(find.textContaining('Saisissez d\'abord le CC'), findsOneWidget);
      await fermer(tester);
    });

    testWidgets('n\'affiche que les ECU au CC saisi', (tester) async {
      await lancerPage(
        tester,
        SimulateurPage(semestre: maquette.semestre(1)),
        initiales: {
          's1_langages_c': NoteEcu(ecuId: 's1_langages_c', cc: s('10')),
          's1_algo_base': NoteEcu(
            ecuId: 's1_algo_base',
            cc: const Note.absent(),
          ),
        },
      );
      expect(find.text('Introduction au langage C'), findsOneWidget);
      expect(find.text('Algorithmique de base'), findsNothing);
      expect(find.text('5,00'), findsOneWidget);
      expect(find.text('10,00'), findsWidgets);
      // Autre ECU de l'UE manquant.
      expect(
        find.text(
          'Saisissez d\'abord Outils bureautique pour calculer ce seuil.',
        ),
        findsOneWidget,
      );
      await fermer(tester);
    });

    testWidgets('préselection, atteint et impossible', (tester) async {
      await lancerPage(
        tester,
        SimulateurPage(
          semestre: maquette.semestre(1),
          ecuId: 's1_algo_structures',
        ),
        initiales: notesExemple(),
      );

      final cc = find.byType(TextField);
      expect(tester.widget<TextField>(cc).controller!.text, '6,60');
      // La liste d'ECU est longue : le champ CC a été amené à l'écran.
      expect(tester.getTopLeft(cc).dy, lessThan(800));
      expect(tester.getTopLeft(cc).dy, greaterThanOrEqualTo(0));

      await tester.enterText(cc, '20');
      await tester.pump();
      expect(find.text('Atteint'), findsWidgets);
      expect(
        find.text('Objectif atteint quelle que soit la note d\'ET'),
        findsWidgets,
      );

      await tester.enterText(cc, '25');
      await tester.pump();
      expect(
        find.text('La note doit être comprise entre 0 et 20'),
        findsOneWidget,
      );
      expect(
        find.text('Saisissez un CC valide pour calculer ce seuil.'),
        findsNWidgets(3),
      );

      await fermer(tester);
    });

    testWidgets('impossible : affiche la note théorique', (tester) async {
      await lancerPage(
        tester,
        SimulateurPage(semestre: maquette.semestre(1), ecuId: 's1_langages_c'),
        initiales: {
          's1_langages_c': NoteEcu(ecuId: 's1_langages_c', cc: s('0')),
          's1_langages_bureautique': NoteEcu(
            ecuId: 's1_langages_bureautique',
            cc: s('7'),
            et: s('7'),
          ),
        },
      );
      expect(find.text('Impossible'), findsOneWidget);
      expect(find.text('Il faudrait 21,65 sur 20'), findsOneWidget);
      expect(carte('Impossible'), findsWidgets);
      await fermer(tester);
    });

    testWidgets('un autre ECU éliminatoire : raison explicite', (tester) async {
      await lancerPage(
        tester,
        SimulateurPage(semestre: maquette.semestre(1), ecuId: 's1_algo_base'),
        initiales: notesExemple(),
      );
      expect(
        find.text('Structures de données : déjà sous la note éliminatoire'),
        findsOneWidget,
      );
      await fermer(tester);
    });

    testWidgets('la simulation n\'enregistre rien', (tester) async {
      final initiales = notesExemple();
      await lancerPage(
        tester,
        SimulateurPage(semestre: maquette.semestre(1)),
        initiales: initiales,
      );
      await tester.enterText(find.byType(TextField), '20');
      await tester.pump();
      await tester.ensureVisible(find.text('Structures de données'));
      await tester.pump();
      await tester.tap(find.text('Structures de données'));
      await stabiliser(tester);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '6,60',
      );
      expect(notes.notes, initiales);
      await fermer(tester);
    });
  });

  group('Comprendre le LMD', () {
    testWidgets('six notions, règles exactes et pied de page', (tester) async {
      await lancerPage(tester, const ComprendrePage());

      expect(find.text('Le LMD en 6 notions'), findsOneWidget);
      expect(find.byTooltip('Retour'), findsNothing);
      for (final titre in [
        'UE et ECU',
        'Les moyennes',
        'Valider une UE',
        'Les crédits',
        'La capitalisation',
        'Le rattrapage',
      ]) {
        expect(find.text(titre), findsNWidgets(2)); // puce + carte
      }
      expect(
        find.text('Moyenne d\'un ECU = 0,4 × CC + 0,6 × ET.'),
        findsOneWidget,
      );
      expect(find.textContaining('Un 7,00 est accepté'), findsOneWidget);
      expect(
        find.textContaining('NV avec une moyenne de 11,20'),
        findsOneWidget,
      );
      expect(find.text('Bientôt disponible'), findsOneWidget);
      expect(
        find.text(
          'Les résultats affichés sont indicatifs. En cas de doute, le relevé '
          'officiel de l\'ESGIS fait foi.',
        ),
        findsOneWidget,
      );
      await fermer(tester);
    });

    testWidgets('une puce fait défiler jusqu\'à sa carte', (tester) async {
      await lancerPage(tester, const ComprendrePage());
      final carte = find.text('Le rattrapage').last;
      final avant = tester.getTopLeft(carte).dy;
      await tester.tap(find.text('Le rattrapage').first);
      await tester.pump(const Duration(milliseconds: 500));
      await stabiliser(tester);
      expect(tester.getTopLeft(carte).dy, lessThan(avant));
      expect(tester.getTopLeft(carte).dy, lessThan(800));
      await fermer(tester);
    });
  });

  testWidgets('thème sombre : aucun débordement sur les nouveaux écrans', (
    tester,
  ) async {
    await lancerPage(
      tester,
      SimulateurPage(semestre: maquette.semestre(1)),
      initiales: notesExemple(),
      luminosite: Brightness.dark,
    );
    expect(tester.takeException(), isNull);
    await fermer(tester);
  });
}
