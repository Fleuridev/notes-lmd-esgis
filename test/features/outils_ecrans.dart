import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_lmd_esgis/data/providers.dart';
import 'package:notes_lmd_esgis/data/repositories/maquette_repository.dart';
import 'package:notes_lmd_esgis/domain/models/note_ecu.dart';

import '../helpers.dart';
import 'faux_repositories.dart';

/// Loads the real fonts: layout checks then match what users actually see,
/// instead of the wide glyphs of the default test font.
Future<void> chargerPolices() async {
  ByteData lire(String chemin) =>
      ByteData.sublistView(File(chemin).readAsBytesSync());

  final manrope = FontLoader('Manrope');
  for (final g in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    manrope.addFont(Future.value(lire('assets/fonts/Manrope-$g.ttf')));
  }
  await manrope.load();

  final racine = Platform.environment['FLUTTER_ROOT'];
  final icones = File(
    '$racine/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (racine != null && icones.existsSync()) {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(lire(icones.path)))).load();
  }
}

/// pumpAndSettle never settles while a progress indicator spins.
Future<void> stabiliser(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void definirEcran(WidgetTester tester, Size taille) {
  tester.view.physicalSize = taille;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

ProviderScope portee({
  required FauxParcoursRepository parcours,
  required FauxNotesRepository notes,
  required Widget child,
}) => ProviderScope(
  overrides: [
    parcoursRepositoryProvider.overrideWithValue(parcours),
    notesRepositoryProvider.overrideWithValue(notes),
    maquetteRepositoryProvider.overrideWithValue(
      MaquetteRepository(bundle: FichierBundle()),
    ),
  ],
  child: child,
);

/// Replaces the tree so providers and streams shut down before the test ends.
Future<void> fermer(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Données du brief : S1 à 8 crédits sur 30.
Map<String, NoteEcu> notesExemple() {
  NoteEcu n(String id, String cc, [String? et]) => NoteEcu(
    ecuId: id,
    cc: s(cc),
    et: et == null ? const Note.nonSaisie() : s(et),
  );
  return {
    for (final note in [
      n('s1_algebre_logique', '14', '14'),
      n('s1_algebre_lineaire', '12,80', '12,80'),
      n('s1_algo_base', '15,80', '15,80'),
      n('s1_algo_structures', '6,60', '6,60'),
      n('s1_langages_bureautique', '14', '15'),
      n('s1_langages_c', '12', '11'),
      n('s1_electronique_electricite', '9', '9'),
      n('s1_electronique_analogique', '8,50', '8,50'),
      n('s1_electronique_architecture', '9,20', '9,20'),
      n('s1_langue_expression', '12,20', '12,20'),
      n('s1_langue_anglais', '15'),
    ])
      note.ecuId: note,
  };
}
