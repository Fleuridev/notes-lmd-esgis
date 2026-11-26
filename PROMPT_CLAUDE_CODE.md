# Projet : Application Flutter « Notes LMD ESGIS » — Version bêta

## Contexte
Application mobile pour aider les étudiants de l'ESGIS (Bénin) à saisir leurs notes et à comprendre le système LMD (REESAO/CAMES) : moyennes des ECU et des UE, validation des UE, crédits acquis.
Filière de la bêta : **Licence 1 – Informatique Réseaux et Télécommunication (L1 IRT), semestres 1 et 2**.
Toute l'interface est en **français**. L'application fonctionne **hors ligne**, sans backend.

## Stack imposée
- Flutter (dernière version stable), Dart avec null-safety, Material 3
- Gestion d'état : `flutter_riverpod`
- Persistance locale : `drift` (SQLite)
- Calculs : le package `decimal`, ou des entiers en centièmes. **Jamais de `double` pour les calculs de notes** : il faut des arrondis exacts.
- Tests : `flutter_test`

## Architecture
```
lib/
  core/           # thème, constantes, utils d'arrondi
  domain/
    models/       # Semestre, UE, ECU, NoteECU, ResultatUE, ResultatSemestre
    engine/       # moteur de calcul PUR (aucune dépendance Flutter)
    policies/     # RattrapagePolicy (interface + implémentation par défaut)
  data/
    maquettes/    # maquette L1 IRT en JSON (assets) + loader
    db/           # drift : tables, DAO
  features/
    onboarding/ dashboard/ saisie_notes/ detail_ue/ simulateur/
test/
  engine/         # tests unitaires du moteur basés sur le PV réel
```
Le moteur de calcul doit être **pur, sans état, entièrement testé**. Il ne doit dépendre ni de l'UI ni de la base de données.

## Règles de calcul (source : procès-verbal de délibération S1 2024-2025)

Tous ces paramètres sont regroupés dans une classe `ReglesCalcul`, configurable :

| Paramètre | Valeur |
|---|---|
| poidsCC | 0,4 |
| poidsET | 0,6 |
| seuilValidationUE | 10 |
| noteEliminatoireECU | 7 |
| decimales | 2 |

1. **Moyenne ECU** = 0,4 × CC + 0,6 × ET
   - Une note absente vaut 0.
   - Si les deux notes sont absentes, l'ECU est « non saisi » (distinct de 0) et l'UE reste « incomplète ».
2. **Moyenne UE** = Σ(moyECU × coef) / Σ coef
3. **Arrondi** : demi supérieur (half-up) à 2 décimales, en arithmétique décimale exacte.
   - Exemple : (16,40 + 15,65) / 2 = 16,025 → **16,03**.
   - Les comparaisons aux seuils se font sur la valeur arrondie.
4. **Validation UE (V)** : les deux conditions doivent être remplies :
   - moyUE ≥ 10
   - aucun ECU de l'UE n'a une note < 7

   Dans tous les autres cas, l'UE est NV. Si une UE est NV, exposer la cause : `MOYENNE_INSUFFISANTE` et/ou `NOTE_ELIMINATOIRE` (avec la liste des ECU bloquants).
5. **Crédits** : une UE validée rapporte tous ses crédits, une UE non validée rapporte 0. Pas de crédits partiels par ECU.
6. **Pas de compensation entre UE.**
7. **Moyenne semestrielle (indicative)** = Σ(moyUE × créditsUE) / 30.
   - L'afficher avec la mention « indicative – non officielle ».
   - Elle n'intervient dans aucune validation.
8. **Rattrapage : NON implémenté dans la bêta** (règle en attente de confirmation par l'école).
   - Créer l'interface `RattrapagePolicy` avec une seule implémentation `AucunRattrapage`, qui ignore la note de rattrapage.
   - Prévoir le champ `noteRattrapage` (nullable) dans le modèle et la base, mais le désactiver dans l'UI avec un badge « Bientôt disponible ».

## Maquette L1 IRT (à mettre en JSON dans `assets/maquettes/l1_irt.json`)
Le coefficient d'un ECU est égal à ses crédits. Les crédits d'une UE sont la somme des coefficients de ses ECU. Chaque semestre totalise 30 crédits.

**Semestre 1**

| UE | ECU (coef) | Crédits |
|---|---|---|
| Analyse : études des réels et calcul intégral | Ensemble des réels (2), Analyse : fonctions réelles d'une variable réelle (2), Analyse : calcul intégral et équations différentielles (2) | 6 |
| Algèbre | Logique élémentaire et calcul algébrique (2), Algèbre linéaire (2) | 4 |
| Algorithmique et structures de données | Algorithmique de base (3), Structures de données (3) | 6 |
| Langages de programmation | Outils bureautique (2), Introduction au langage C (2) | 4 |
| Électronique et informatique | Électricité générale (2), Électronique analogique (2), Architecture matérielle des ordinateurs (2) | 6 |
| Langue et communication | Techniques d'expression écrite et orale (2), Anglais général (2) | 4 |

**Semestre 2** (le regroupement des ECU en UE est déduit de la maquette ; ajouter `"aConfirmer": true` dans le JSON)

| UE | ECU (coef) | Crédits |
|---|---|---|
| Analyse informatique | Merise (2), Concepts des bases de données relationnelles (2), Langage SQL (2) | 6 |
| Développement web | HTML, CSS, JavaScript (2), Langages PHP et MySQL (2) | 4 |
| Architecture et réseaux informatiques | Bases des réseaux informatiques (3), Circuits logiques programmables (2) | 5 |
| Systèmes d'information et OS | Introduction aux systèmes d'information d'entreprise (2), Architecture des systèmes d'exploitation (2) | 4 |
| Systèmes d'exploitation | Système d'exploitation Windows (2), Système d'exploitation Linux (2) | 4 |
| Introduction à la comptabilité et à l'économie | Introduction à la comptabilité (2), Économie et organisation des entreprises (2) | 4 |
| Immersion en entreprise | Découverte de l'entreprise (2), Sorties pédagogiques (1) | 3 |

Le loader doit vérifier au chargement que chaque semestre totalise bien 30 crédits.

## Tests obligatoires (valeurs réelles du PV — tous doivent passer)

**Moyenne ECU**
- CC 15, ET 18 → 16,80
- CC 15, ET absent → 6,00
- CC absent, ET 8,5 → 5,10
- CC 17,5, ET 4,5 → 9,70

**Validation UE** (ECU de même coefficient sauf mention contraire)

| moyECU | Coef | moyUE | Statut |
|---|---|---|---|
| [0,80 ; 10,20 ; 5,40] | — | 5,47 | NV (moyenne + éliminatoire) |
| [16,80 ; 6,80] | — | 11,80 | NV (éliminatoire seule) |
| [8,20 ; 14,80] | 3 / 3 | 11,50 | V, 6 crédits |
| [6,60 ; 15,80] | 3 / 3 | 11,20 | NV |
| [7,00 ; 9,80 ; 16,50] | — | 11,10 | V (7 est accepté) |
| [15,50 ; 7,20] | — | 11,35 | V |
| [13,60 ; 10,40 ; 9,70] | — | 11,23 | V |
| [14,00 ; 10,30 ; 6,00] | — | 10,10 | NV |
| [16,40 ; 15,65] | — | 16,03 | V (test d'arrondi) |

**Semestre complet**
- Étudiant avec les moyennes UE 12,53 / 16,03 / 14,90 / 16,00 / 15,57 / 16,09, toutes V → **30/30 crédits**.
- Étudiant avec Langages V (4 crédits) + Électronique V (6 crédits), autres UE NV → **10/30 crédits**.

## Écrans de la bêta
1. **Onboarding** : choix de la filière (L1 IRT seulement pour l'instant) et de l'année universitaire.
2. **Tableau de bord semestre** :
   - crédits acquis /30 (jauge)
   - moyenne indicative
   - liste des UE avec leur statut (V vert, NV rouge, Incomplète gris)
   - onglets S1 / S2
3. **Saisie des notes** par UE : champs CC et ET par ECU (0–20, virgule décimale acceptée), calcul en direct.
4. **Détail UE** :
   - moyenne de chaque ECU, moyenne de l'UE
   - cause du NV en langage simple, par exemple : « Structures de données : 6,60 < 7 (note éliminatoire) »
5. **Simulateur « note visée »** : pour un ECU dont le CC est saisi, afficher la note d'ET minimale pour :
   - (a) atteindre 7
   - (b) atteindre 10
   - (c) valider l'UE compte tenu des autres ECU

   Afficher « impossible » si le résultat dépasse 20.
6. **Écran « Comprendre le LMD »** : explication statique des règles ci-dessus (UE, ECU, crédits, note éliminatoire, capitalisation).

## Contraintes
- Accessibilité de base :
  - contrastes AA
  - tailles de texte ≥ 14 sp
  - le statut V/NV ne doit jamais être indiqué uniquement par la couleur (ajouter une icône et un texte)
- Le moteur de calcul a une couverture de tests ≥ 90 %.
- Aucune donnée personnelle n'est envoyée : tout reste en local.
- Le code et les commentaires sont en français pour le domaine (UE, ECU, crédits), en anglais pour la technique.

## Déroulé — travaille par phases et arrête-toi après chacune pour validation
1. **Phase 1** : initialisation du projet, modèles, moteur de calcul, `ReglesCalcul`, `RattrapagePolicy`, maquette JSON + loader, **tous les tests ci-dessus au vert**.
2. **Phase 2** : base drift + repositories + providers Riverpod.
3. **Phase 3** : écrans tableau de bord, saisie, détail UE.
4. **Phase 4** : simulateur + écran « Comprendre le LMD » + onboarding.
5. **Phase 5** : polish UI, gestion des cas limites, build APK de test.

**Commence maintenant par la Phase 1.** À la fin de la phase, affiche le résultat de `flutter test` et liste les points ambigus éventuels.
