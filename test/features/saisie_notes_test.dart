import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/data/maquettes/maquette_loader.dart';
import 'package:notes_lmd_esgis/domain/models/maquette.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';
import 'package:notes_lmd_esgis/domain/models/parcours.dart';
import 'package:notes_lmd_esgis/features/saisie_notes/saisie_notes_page.dart';
import 'package:notes_lmd_esgis/features/saisie_notes/tableau_saisie_large.dart';
import 'package:notes_lmd_esgis/theme/app_theme.dart';

import '../helpers.dart';
import 'faux_repositories.dart';
import 'outils_ecrans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Maquette maquette;
  late FauxNotesRepository notes;

  setUpAll(() async {
    maquette = await chargerMaquette('l1_irt', bundle: FichierBundle());
    await chargerPolices();
  });

  Finder champ(String ecu, String type) => find.descendant(
    of: find.byKey(ValueKey('${ecu}_$type')),
    matching: find.byType(TextField),
  );

  Finder bouton(String texte) => find.ancestor(
    of: find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is OutlinedButton || w is FilledButton,
      ),
      matching: find.text(texte),
    ),
    matching: find.byWidgetPredicate(
      (w) => w is OutlinedButton || w is FilledButton,
    ),
  );

  bool aLeFocus(WidgetTester tester, String ecu, String type) =>
      tester.widget<TextField>(champ(ecu, type)).focusNode!.hasFocus;

  Future<void> lancer(
    WidgetTester tester,
    Widget Function(Semestre s1) page, {
    Size taille = const Size(360, 800),
    double echelle = 1,
    Brightness luminosite = Brightness.light,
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
            anneeUniversitaire: '2026-2027',
          ),
        ),
        notes: notes,
        child: MaterialApp(
          theme: construireTheme(luminosite),
          builder: (context, enfant) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(echelle)),
            child: enfant!,
          ),
          home: page(maquette.semestre(1)),
        ),
      ),
    );
    await stabiliser(tester);
  }

  Widget pageSemestre(Semestre s) => SaisieNotesPage(semestre: s);
  Widget pageUe(Semestre s) => SaisieNotesPage(
    semestre: s,
    ue: s.ues.firstWhere((u) => u.id == 's1_langages'),
  );

  testWidgets('contenu limité au formulaire (§6.3)', (tester) async {
    await lancer(tester, pageUe);

    expect(find.text('Saisie des notes · S1'), findsOneWidget);
    for (final t in ['ECU', 'CC', 'ET', 'Moy.']) {
      expect(find.text(t), findsWidgets);
    }
    expect(find.text('Langages de programmation'), findsOneWidget);
    expect(find.text('4 crédits'), findsOneWidget);
    expect(find.text('Ratt.'), findsNothing);
    expect(find.text('Outils bureautique'), findsOneWidget);
    expect(bouton('ABS'), findsOneWidget);
    expect(bouton('Effacer'), findsOneWidget);
    expect(bouton('Suivant'), findsOneWidget);

    expect(find.textContaining('Rattrapage'), findsNothing);
    expect(find.textContaining('Crédits acquis'), findsNothing);
    expect(find.textContaining('Non validée'), findsNothing);
    expect(find.text('En attente'), findsNothing);
    expect(find.text('Incomplète'), findsNothing);
    await fermer(tester);
  });

  testWidgets('calcul à chaque frappe, erreur, virgule et point', (
    tester,
  ) async {
    await lancer(tester, pageUe);
    const e = 's1_langages_bureautique';

    await tester.enterText(champ(e, 'cc'), '14');
    await tester.pump();
    expect(find.text('5,60'), findsNothing); // ECU partiel : pas de moyenne

    await tester.enterText(champ(e, 'et'), '25');
    await tester.pump();
    expect(
      find.text('La note doit être comprise entre 0 et 20'),
      findsOneWidget,
    );
    expect(notes.notes[e]!.et, const Note.nonSaisie());

    await tester.enterText(champ(e, 'et'), '15.5');
    await tester.pump();
    expect(find.text('La note doit être comprise entre 0 et 20'), findsNothing);
    expect(find.text('14,90'), findsOneWidget);

    await tester.enterText(champ(e, 'et'), '15,5');
    await tester.pump();
    expect(find.text('14,90'), findsOneWidget);

    await stabiliser(tester);
    expect(notes.notes[e], NoteEcu(ecuId: e, cc: s('14'), et: s('15,5')));
    await fermer(tester);
  });

  testWidgets('ABS par le bouton, avec icône d\'alerte et sans étiquette', (
    tester,
  ) async {
    await lancer(tester, pageUe);
    const e = 's1_langages_c';

    expect(
      tester.widget<OutlinedButton>(bouton('ABS')).onPressed,
      isNull,
      reason: 'aucune cellule focalisée',
    );

    await tester.enterText(champ(e, 'cc'), '12');
    await tester.tap(champ(e, 'et'));
    await tester.pump();
    await tester.tap(bouton('ABS'));
    await stabiliser(tester);

    expect(find.text('4,80'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(find.text('ABS'), findsNWidgets(2)); // bouton + cellule
    expect(aLeFocus(tester, e, 'et'), isTrue, reason: 'focus conservé');
    expect(notes.notes[e]!.et, const Note.absent());

    // Annuler « absent » : la moyenne redevient indisponible.
    await tester.tap(bouton('ABS'));
    await stabiliser(tester);
    expect(find.text('4,80'), findsNothing);
    expect(notes.notes[e]!.et, const Note.nonSaisie());
    await fermer(tester);
  });

  testWidgets('saisie « abs » reconnue, sans erreur en cours de frappe', (
    tester,
  ) async {
    await lancer(tester, pageUe);
    const e = 's1_langages_c';

    await tester.enterText(champ(e, 'cc'), '12');
    await tester.enterText(champ(e, 'et'), 'a');
    await tester.pump();
    expect(find.textContaining('Format invalide'), findsNothing);

    await tester.enterText(champ(e, 'et'), 'AbS');
    await stabiliser(tester);
    expect(find.text('4,80'), findsOneWidget);
    expect(notes.notes[e]!.et, const Note.absent());
    await fermer(tester);
  });

  testWidgets('Effacer vide la dernière cellule focalisée', (tester) async {
    await lancer(tester, pageUe);
    const e = 's1_langages_c';

    await tester.enterText(champ(e, 'cc'), '12');
    await tester.enterText(champ(e, 'et'), '11');
    await tester.pump();
    expect(find.text('11,40'), findsOneWidget);

    await tester.tap(bouton('Effacer'));
    await stabiliser(tester);
    expect(find.text('11,40'), findsNothing);
    expect(notes.notes[e], NoteEcu(ecuId: e, cc: s('12')));
    expect(aLeFocus(tester, e, 'et'), isTrue);
    await fermer(tester);
  });

  testWidgets('Suivant parcourt CC → ET → ECU suivant', (tester) async {
    await lancer(tester, pageUe);
    const a = 's1_langages_bureautique';
    const b = 's1_langages_c';

    Future<void> suivant() async {
      await tester.tap(bouton('Suivant'));
      await stabiliser(tester);
    }

    await suivant();
    expect(aLeFocus(tester, a, 'cc'), isTrue);
    await suivant();
    expect(aLeFocus(tester, a, 'et'), isTrue);
    await suivant();
    expect(aLeFocus(tester, b, 'cc'), isTrue);
    await suivant();
    expect(aLeFocus(tester, b, 'et'), isTrue);
    await suivant();
    expect(aLeFocus(tester, b, 'et'), isFalse, reason: 'dernière cellule');
    await fermer(tester);
  });

  testWidgets('Suivant fait défiler jusqu\'à une cellule hors écran', (
    tester,
  ) async {
    await lancer(tester, pageSemestre);
    for (var i = 0; i < 16; i++) {
      await tester.tap(bouton('Suivant'));
      await stabiliser(tester);
    }
    // 6 cellules d'Analyse + 4 d'Algèbre + 4 d'Algo, puis CC et ET.
    expect(aLeFocus(tester, 's1_langages_bureautique', 'et'), isTrue);
    final focus = tester.getRect(
      find.byWidgetPredicate(
        (w) => w is TextField && (w.focusNode?.hasFocus ?? false),
      ),
    );
    expect(focus.top, greaterThanOrEqualTo(0));
    expect(focus.bottom, lessThanOrEqualTo(800));
    await fermer(tester);
  });

  testWidgets('une note enregistrée ailleurs met à jour le tableau', (
    tester,
  ) async {
    await lancer(tester, pageUe);
    const e = 's1_langages_c';
    await notes.enregistrer(1, NoteEcu(ecuId: e, cc: s('12'), et: s('11')));
    await stabiliser(tester);
    expect(find.text('11,40'), findsOneWidget);
    expect(find.text('12,00'), findsOneWidget);
    await fermer(tester);
  });

  for (final (largeur, echelle) in [
    (360.0, 1.0),
    (360.0, 1.3),
    (360.0, 1.5),
    (320.0, 1.0),
    (390.0, 1.0),
  ]) {
    testWidgets('sans défilement horizontal à $largeur dp, texte ×$echelle', (
      tester,
    ) async {
      await lancer(
        tester,
        pageSemestre,
        taille: Size(largeur, 800),
        echelle: echelle,
        initiales: notesExemple(),
      );

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal,
        ),
        findsNothing,
      );
      for (final t in ['cc', 'et']) {
        final r = tester.getRect(champ('s1_algo_structures', t));
        expect(r.right, lessThanOrEqualTo(largeur));
        expect(r.height, greaterThanOrEqualTo(48));
      }
      // Moyenne éliminatoire visible en entier : aucun débordement levé.
      expect(find.text('6,60'), findsWidgets);
      expect(tester.takeException(), isNull);
      await fermer(tester);
    });
  }

  testWidgets('les cellules sont annoncées avec leur ECU', (tester) async {
    final poignee = tester.ensureSemantics();
    await lancer(tester, pageUe);
    expect(
      find.bySemanticsLabel(RegExp(r'Outils bureautique, CC')),
      findsOneWidget,
    );
    await fermer(tester);
    poignee.dispose();
  });

  group('TableauSaisieLarge', () {
    Widget page(Semestre s) => Scaffold(
      body: SingleChildScrollView(child: TableauSaisieLarge(semestre: s)),
    );

    testWidgets('une ligne par ECU, statut, total, sans Suivant', (
      tester,
    ) async {
      await lancer(
        tester,
        page,
        taille: const Size(1280, 800),
        initiales: notesExemple(),
      );

      for (final t in ['UE / ECU', 'Coef', 'CC', 'ET', 'Moy.', 'Statut']) {
        expect(find.text(t), findsWidgets);
      }
      expect(find.text('Moyenne UE : 11,20'), findsOneWidget);
      expect(find.text('Moyenne UE : 13,40'), findsOneWidget);
      // La pastille d'UE tient sur une ligne, sans être coupée.
      expect(
        tester.getSize(find.text('NV · Non validée').first).height,
        lessThan(30),
      );
      expect(find.text('Éliminatoire'), findsOneWidget);
      expect(find.text('En attente'), findsOneWidget);
      expect(find.text('Crédits acquis : 8 / 30'), findsOneWidget);
      expect(find.text('Moyenne indicative : —'), findsOneWidget);
      expect(bouton('ABS'), findsOneWidget);
      expect(find.text('Suivant'), findsNothing);

      // Une seule ligne : les cellules et l'intitulé sont alignés.
      final y = tester.getCenter(champ('s1_algo_base', 'cc')).dy;
      expect(tester.getCenter(find.text('Algorithmique de base')).dy, y);
      await fermer(tester);
    });

    testWidgets('recalcule et enregistre à chaque frappe', (tester) async {
      await lancer(tester, page, taille: const Size(1280, 800));
      const e = 's1_langages_c';
      await tester.enterText(champ(e, 'cc'), '12');
      await tester.enterText(champ(e, 'et'), '11');
      await stabiliser(tester);
      expect(find.text('11,40'), findsOneWidget);
      expect(notes.notes[e], NoteEcu(ecuId: e, cc: s('12'), et: s('11')));
      await fermer(tester);
    });

    testWidgets('trop étroit : défilement limité au conteneur', (tester) async {
      await lancer(tester, page, taille: const Size(600, 800));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await fermer(tester);
    });
  });
}
