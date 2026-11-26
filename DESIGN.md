# DESIGN.md — Notes LMD ESGIS (bêta)

> Spécification de design à appliquer à l'application Flutter existante.
> **Objectif : mettre à jour l'interface uniquement.** Ne pas modifier la logique de calcul (moyennes, validation des UE, crédits), le stockage local ni les modèles de données.

---

## 0. Instructions pour Claude Code

1. Lis d'abord la structure du projet (`lib/`, `pubspec.yaml`, thème actuel, écrans existants) avant de modifier quoi que ce soit.
2. Centralise **toutes** les couleurs, tailles et rayons dans le thème (`lib/theme/`) : aucune couleur codée en dur dans les écrans.
3. Applique la charte (§1 à §4), puis reprends chaque écran (§6) l'un après l'autre.
4. Conserve le vocabulaire : **UE, ECU, CC, ET, V, NV, Ratt., ABS**. Ne jamais écrire « module » ou « matière ».
5. Interface 100 % en français, virgule décimale (`12,50`).
6. Vérifie à la fin la liste d'acceptation (§9) et lance `flutter analyze`.

---

## 1. Charte graphique (tirée du logo ESGIS)

Trois couleurs franches, sur fond blanc. **Pas de dégradé, pas de fonds pastel décoratifs, plus de bleu.**

| Rôle | Nom | Hex | Usage |
|---|---|---|---|
| Marque / action | Rouge ESGIS | `#BF1E2D` | Barre du haut (aplat), bouton principal, champ actif |
| Accent / sélection | Or | `#F4BE3E` | Indicateur de l'onglet actif, badge « Bêta », repères pédagogiques |
| Texte / structure | Encre | `#1A1A1A` | Texte, en-tête noir du tableau de saisie |
| Fond | Blanc / Gris | `#FFFFFF` / `#F5F5F5` | Cartes / fond d'écran |

**Proportions visées par écran :** ~60 % blanc/gris · ~22 % encre · ~12 % rouge · ~6 % or.

**Règles d'usage**
1. **Rouge = marque et action.** Une seule action rouge (bouton plein) par écran.
2. **Or = « où je suis ».** Toujours avec texte encre `#1A1A1A` dessus (jamais de texte blanc sur l'or).
3. **Encre et blanc pour tout le reste.** Cartes blanches, bordure `#DDDDDD`.
4. **Couleurs de statut** (vert, rouge, gris, ambre) **uniquement** dans les pastilles et indicateurs de résultat.
5. Un statut n'est **jamais** indiqué par la couleur seule : toujours **icône + texte**.

### Logo
- Fichier fourni : `logo-esgis.png` → à placer dans `assets/images/logo_esgis.png` et déclarer dans `pubspec.yaml`.
- Toujours posé sur une **plaque blanche** (`#FFFFFF`, rayon 12, padding 8×12), en thème clair comme en sombre.
- Hauteur : 30 dp (mobile), 28 dp (barre web), 64 dp (grand format).
- ⚠️ L'app n'est pas officielle : obtenir l'accord de l'ESGIS avant toute publication sur les stores.

---

## 2. Tokens de couleur

### 2.1 Thème clair

| Token | Hex | Contraste |
|---|---|---|
| `background` | `#F5F5F5` | — |
| `surface` | `#FFFFFF` | — |
| `surfaceContainer` | `#EFEFEF` | — |
| `ueRowBackground` | `#FAFAFA` | — |
| `onSurface` (texte) | `#1A1A1A` | 17,4:1 sur blanc |
| `onSurfaceVariant` (texte secondaire) | `#555555` | 7,5:1 sur blanc |
| `outline` | `#DDDDDD` | — |
| `outlineVariant` (séparateurs internes) | `#EBEBEB` | — |
| `primary` (fond bouton, barre) | `#BF1E2D` | blanc dessus 6,1:1 |
| `onPrimary` | `#FFFFFF` | — |
| `primaryText` (rouge en texte / bordure focus) | `#BF1E2D` | 6,1:1 sur blanc |
| `accent` (or) | `#F4BE3E` | encre dessus 10,2:1 |
| `onAccent` | `#1A1A1A` | — |
| `appBar` | `#BF1E2D` | — |
| `onAppBar` | `#FFFFFF` | — |
| `tableHeader` | `#1A1A1A` | — |
| `onTableHeader` | `#FFFFFF` | — |
| `inputFill` | `#FFFFFF` | — |

### 2.2 Thème sombre

| Token | Hex | Contraste |
|---|---|---|
| `background` | `#121212` | — |
| `surface` | `#1E1E1E` | — |
| `surfaceContainer` | `#2A2A2A` | — |
| `ueRowBackground` | `#232323` | — |
| `onSurface` | `#F2F2F2` | 14,9:1 |
| `onSurfaceVariant` | `#B3B3B3` | 7,9:1 sur `#1E1E1E` |
| `outline` | `#383838` | — |
| `outlineVariant` | `#2C2C2C` | — |
| `primary` | `#BF1E2D` | blanc dessus 6,1:1 |
| `onPrimary` | `#FFFFFF` | — |
| `primaryText` | `#FF8A80` | 7,3:1 sur `#1E1E1E` |
| `accent` | `#F4BE3E` | — |
| `onAccent` | `#1A1A1A` | — |
| `appBar` | `#8C1420` | blanc dessus 9,4:1 |
| `onAppBar` | `#FFFFFF` | — |
| `tableHeader` | `#2E2E2E` | — |
| `onTableHeader` | `#F2F2F2` | — |
| `inputFill` | `#171717` | — |

> En sombre, le rouge `#BF1E2D` reste la couleur des **fonds** (boutons). Pour du **texte rouge, une bordure de focus ou un bouton radio**, utiliser `primaryText` (`#FF8A80`).

### 2.3 Couleurs de statut (texte / fond)

| Statut | Clair | Sombre | Icône |
|---|---|---|---|
| V · Validée | `#1B5E20` / `#E8F5E9` (7,0:1) | `#8FD19E` / `#16301C` | cercle + coche |
| NV · Non validée | `#B71C1C` / `#FFEBEE` (5,7:1) | `#FFB3AC` / `#3D1717` | cercle + croix |
| Incomplète | `#424242` / `#EEEEEE` (8,7:1) | `#C9CDD4` / `#2A3039` | cercle en pointillés |
| En attente | `#6D4C00` / `#FFF3E0` (7,1:1) | `#F5C878` / `#33280F` | horloge |
| Éliminatoire (ECU < 7) | = NV | = NV | triangle d'alerte |
| ABS | `#424242` / `#EEEEEE` | `#C9CDD4` / `#2A3039` | texte « ABS » en gras |

### 2.4 Implémentation Flutter conseillée

```dart
// lib/theme/app_colors.dart
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color appBar, onAppBar, primaryText, accent, onAccent;
  final Color tableHeader, onTableHeader, ueRowBackground, inputFill, outlineVariant;
  final Color vText, vBg, nvText, nvBg, incText, incBg, attText, attBg;
  const AppColors({ /* … tous requis … */ });

  static const light = AppColors(
    appBar: Color(0xFFBF1E2D), onAppBar: Color(0xFFFFFFFF),
    primaryText: Color(0xFFBF1E2D),
    accent: Color(0xFFF4BE3E), onAccent: Color(0xFF1A1A1A),
    tableHeader: Color(0xFF1A1A1A), onTableHeader: Color(0xFFFFFFFF),
    ueRowBackground: Color(0xFFFAFAFA), inputFill: Color(0xFFFFFFFF),
    outlineVariant: Color(0xFFEBEBEB),
    vText: Color(0xFF1B5E20), vBg: Color(0xFFE8F5E9),
    nvText: Color(0xFFB71C1C), nvBg: Color(0xFFFFEBEE),
    incText: Color(0xFF424242), incBg: Color(0xFFEEEEEE),
    attText: Color(0xFF6D4C00), attBg: Color(0xFFFFF3E0),
  );

  static const dark = AppColors(
    appBar: Color(0xFF8C1420), onAppBar: Color(0xFFFFFFFF),
    primaryText: Color(0xFFFF8A80),
    accent: Color(0xFFF4BE3E), onAccent: Color(0xFF1A1A1A),
    tableHeader: Color(0xFF2E2E2E), onTableHeader: Color(0xFFF2F2F2),
    ueRowBackground: Color(0xFF232323), inputFill: Color(0xFF171717),
    outlineVariant: Color(0xFF2C2C2C),
    vText: Color(0xFF8FD19E), vBg: Color(0xFF16301C),
    nvText: Color(0xFFFFB3AC), nvBg: Color(0xFF3D1717),
    incText: Color(0xFFC9CDD4), incBg: Color(0xFF2A3039),
    attText: Color(0xFFF5C878), attBg: Color(0xFF33280F),
  );
  // copyWith / lerp à implémenter
}

// ColorScheme clair
const lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFFBF1E2D), onPrimary: Color(0xFFFFFFFF),
  secondary: Color(0xFFF4BE3E), onSecondary: Color(0xFF1A1A1A),
  error: Color(0xFFB71C1C), onError: Color(0xFFFFFFFF),
  surface: Color(0xFFFFFFFF), onSurface: Color(0xFF1A1A1A),
  onSurfaceVariant: Color(0xFF555555),
  surfaceContainer: Color(0xFFEFEFEF),
  outline: Color(0xFFDDDDDD),
);
// scaffoldBackgroundColor: Color(0xFFF5F5F5)

// ColorScheme sombre
const darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFBF1E2D), onPrimary: Color(0xFFFFFFFF),
  secondary: Color(0xFFF4BE3E), onSecondary: Color(0xFF1A1A1A),
  error: Color(0xFFFFB3AC), onError: Color(0xFF3D1717),
  surface: Color(0xFF1E1E1E), onSurface: Color(0xFFF2F2F2),
  onSurfaceVariant: Color(0xFFB3B3B3),
  surfaceContainer: Color(0xFF2A2A2A),
  outline: Color(0xFF383838),
);
// scaffoldBackgroundColor: Color(0xFF121212)
```

---

## 3. Typographie

- Police : **IBM Plex Sans** (package `google_fonts`, ou fichiers embarqués pour le hors-ligne — **préférer les fichiers embarqués**, l'app fonctionne sans réseau). Graisses 400, 500, 600, 700.
- **Chiffres tabulaires partout** : `fontFeatures: [FontFeature.tabularFigures()]` dans le `TextTheme`.
- **Minimum 14 sp partout**, y compris dans le tableau.

| Style | Taille / interligne | Graisse | Usage |
|---|---|---|---|
| `displayMedium` | 40 / 44 | 700 | Chiffre au centre de l'anneau de crédits |
| `headlineMedium` | 28 / 34 | 700 | Titre d'écran (onboarding, Comprendre) |
| `headlineSmall` | 24 / 31 | 600 | Intitulé d'UE (fiche UE) |
| `titleLarge` | 20 / 26 | 600 | Titre de barre d'app |
| `titleMedium` | 16 / 22 | 600–700 | Intitulé d'UE (liste, tableau) |
| `bodyLarge` | 16 / 24 | 400 | Texte courant, notes dans les cellules (500) |
| `labelLarge` | 15 / 22 | 500–600 | Libellés, boutons, intitulé ECU |
| `bodyMedium` | 14 / 20 | 400 | Texte secondaire (minimum) |

---

## 4. Espacements, rayons, tailles

- **Espacements** : 4 · 8 · 12 · 16 · 20 · 24 · 32. Marge d'écran mobile **16**, web **32**.
- **Rayons** : 6 (badge) · 10 (cellule de note) · 12 (bouton secondaire, plaque logo) · 14 (pastille, bandeau, bloc tableau) · 16 (carte UE, bouton principal) · 20 (carte résumé) · 28 (bottom sheet).
- **Cibles tactiles ≥ 48 × 48 dp** (icônes seules, cellules, puces).
- Bouton principal : hauteur **56**, rayon 16, fond `primary`, texte blanc 16/600.
- Bouton secondaire : hauteur **56**, contour 1,5 `onSurface`, fond `surface`.
- Barre d'app : hauteur **64**, fond `appBar`, contenu `onAppBar`.
- Ombres : quasi nulles. Les cartes sont délimitées par une **bordure 1 px `outline`**, pas par une ombre.

---

## 5. Composants

### 5.1 Barre d'app (`AppBar`)
- Fond aplat `appBar` (rouge), texte et icônes blancs, sans élévation.
- Écrans secondaires : flèche retour (48 dp) + titre `titleLarge`.
- Tableau de bord : titre « Mes notes » 26/600 + puce parcours en dessous (contour blanc 75 % d'opacité, rayon 8, « L1 IRT · 2026-2027 ▾ ») + icône aide (?) à droite → écran Comprendre.

### 5.2 Barre de navigation (`NavigationBar`)
- 3 destinations : **Semestre** · **Saisie** · **Comprendre**. Hauteur 80, fond `surface`, bordure haute `outline`.
- Indicateur actif : pilule **or** (`accent`) 64×32, icône `onAccent`. Libellé actif 14/600 `onSurface`, inactif 14/500 `onSurfaceVariant`.

### 5.3 Pastille de statut (`StatusChip`)
- Hauteur 30–32, rayon 15–16, padding horizontal 10–12, icône 16 + texte 14/600.
- Variantes UE : `V · Validée`, `NV · Non validée`, `Incomplète` (formes courtes `V`, `NV` autorisées quand l'espace manque).
- Variantes ECU : `Non saisi` (contour `outline`, texte secondaire), `En attente`, `Complet` (contour), `Éliminatoire`.
- `Semantics(label: …)` complet, ex. : « Algorithmique et structures de données, 6 crédits, moyenne 11,20, non validée. Structures de données : 6,60 inférieur à 7, note éliminatoire. »

### 5.4 Anneau de crédits (`CreditRing`) — remplace l'ancienne barre segmentée
- Carte `surface`, rayon 20, bordure `outline`, padding 20, disposition **en ligne** : anneau à gauche, détail à droite.
- Anneau : 132 × 132, rayon 56, **épaisseur 14**, piste `surfaceContainer`, arc de progression **vert `vText`**, départ à 12 h, sens horaire, extrémités droites (`StrokeCap.butt`). Proportion = crédits acquis / 30.
- Centre : nombre acquis `displayMedium` (40/700) + « sur 30 » 14 `onSurfaceVariant`.
- Détail à droite : titre « Crédits · Semestre 1 » 16/600, puis 3 lignes (icône 18 + libellé + valeur en gras alignée à droite) :
  - ✓ (vert) **Acquis** 8
  - ✕ (rouge statut) **Non validés** 12
  - ◌ pointillé (gris) **À compléter** 10
- Implémentation : `CustomPainter` ou `CircularProgressIndicator(value:, strokeWidth: 14)` dans un `Stack`.
- `Semantics(label: "8 crédits acquis sur 30. 12 crédits non validés, 10 crédits à compléter.")`.

### 5.5 Carte UE (`UeCard`)
- `surface`, bordure `outline`, rayon 16, padding 16, entièrement tappable (→ fiche UE).
- Ligne 1 : intitulé `titleMedium` (retour à la ligne autorisé, **jamais tronqué**) + chevron.
- Ligne 2 : « 6 crédits » · « Moy. **11,20** » · espace · `StatusChip`.
- Si NV : une ligne de cause sur fond `nvBg`, texte `nvText` 14, icône triangle, ex. « Structures de données : 6,60 < 7 (note éliminatoire) » ou « Moyenne 8,90 < 10 (moyenne insuffisante) ».
- Si incomplète : ligne neutre « Aucune note saisie » ou « 1 ECU sur 2 à compléter ».

### 5.6 Cellule de note (`GradeCell`)
`TextField` filled, hauteur **48**, rayon 10, texte centré 16/500 tabulaire, clavier `TextInputType.numberWithOptions(decimal: true)`, virgule acceptée, saisie « abs » reconnue.

| État | Bordure | Fond | Texte |
|---|---|---|---|
| Vide | 1,5 `outline` | `inputFill` | placeholder « CC » / « ET » |
| Rempli | 1,5 `outline` | `inputFill` | `onSurface` |
| Actif (focus) | **2 `primaryText`** (rouge) | `inputFill` | `onSurface` |
| Absent | 1,5 `outline` | `incBg` | « ABS » 700 `incText` |
| Erreur | 2 `nvText` | `nvBg` | `nvText` + message dessous : « La note doit être comprise entre 0 et 20 » |
| Désactivé (Ratt.) | 1,5 **pointillés** `outline` | transparent | « — » `onSurfaceVariant`, `Semantics`: « Rattrapage : bientôt disponible » |

### 5.7 Bandeaux (`InfoBanner`)
- Rayon 14, padding 14×16, icône 22 + texte 15/22.
- **Attention** (`attBg` / `attText`, triangle) : « **Composition à confirmer** — les UE du S2 s'afficheront dès la maquette officielle. »
- **Info neutre** (`surfaceContainer` / `onSurface`, i) : « Moyenne indicative – non officielle ».
- **Explication NV** (`nvBg` / `nvText`, triangle).

### 5.8 Résultat du simulateur
- Carte rayon 16, ligne : libellé 16/600 + sous-titre 14 à gauche, valeur à droite.
- Valeur normale : 28/700 `onSurface` (ex. `12,27`).
- **Atteint** : fond `vBg`, texte `vText` 20/700 + « Objectif atteint quelle que soit la note d'ET ».
- **Impossible** : fond `nvBg`, bordure 1,5 `nvText`, texte 20/700 + « Il faudrait 24,00 sur 20 ».
- Indisponible : « — » + « Saisissez d'abord Techniques d'expression pour calculer ce seuil. »

---

## 6. Écrans (mobile d'abord, 390 dp de référence)

> Principe : **une page = un objectif**. Pas d'information en double. Pas de légende ni d'aide sur la page de saisie.

### 6.1 Accueil / onboarding (2 étapes)
**En-tête commun** : bandeau rouge `appBar` (padding 20) contenant logo ESGIS sur plaque blanche + indicateur « 1 / 2 » à droite, puis « Notes LMD » 18/700 + badge **Bêta** (or, texte encre).

**Étape 1 — choix du parcours**
- Titre 32/38/700 : « Vos notes LMD, enfin lisibles. » + sous-titre `onSurfaceVariant`.
- « Votre filière » : carte radio sélectionnée **L1 IRT** (bordure 2 `primaryText`, fond `surface`) « Licence 1 · Informatique Réseaux et Télécommunication ». Carte désactivée en pointillés « Autres filières — Bientôt disponibles » + cadenas.
- « Année universitaire » : `DropdownMenu` hauteur 56 (2026-2027 par défaut).
- Note neutre (fond `surfaceContainer`, cadenas) : « **Hors ligne, sans compte.** Vos notes restent sur cet appareil et ne sont envoyées nulle part. »
- Bouton principal en bas : **Continuer**.

**Étape 2 — présentation**
- Titre « Trois réponses, en quelques secondes. »
- 3 cartes : (1) mini anneau 64 dp « Un anneau sur 30 crédits… » ; (2) les 3 pastilles V / NV / Incomplète ; (3) exemple de cause NV.
- Boutons : **Commencer** (principal) + **Retour** (texte, `primaryText`).

### 6.2 Tableau de bord du semestre
Ordre vertical :
1. Barre d'app rouge (§5.1).
2. `SegmentedButton` **Semestre 1 / Semestre 2** (fond `surfaceContainer`, segment actif `surface` + ombre légère, hauteur 48).
3. S2 uniquement : bandeau **Attention** « Composition à confirmer ».
4. **Anneau de crédits** (§5.4).
5. Carte « Moyenne du semestre » + badge contour « indicative – non officielle ». Tant qu'une UE est incomplète : « Disponible quand toutes les UE sont complètes. Encore 2 UE incomplètes. »
6. Bouton principal **Saisir ou modifier mes notes** (icône crayon). Variante état vide : « Saisir mes premières notes ».
7. Titre « Unités d'enseignement » + liste de `UeCard`.
8. `NavigationBar`.

**Supprimé** : les 3 compteurs (validées / non validées / incomplètes) — le détail de l'anneau suffit.
**S2** : pas de liste d'UE, carte vide en pointillés « Pas encore d'UE pour le S2 — La saisie s'ouvrira avec la composition officielle. »

### 6.3 Saisie des notes — **uniquement le formulaire**
Contenu autorisé, et rien d'autre :
1. Barre d'app rouge : retour + « Saisie des notes · S1 ».
2. Formulaire en tableau (marge 16, rayon 14, bordure `outline`, fond `surface`) :
   - **En-tête noir** (`tableHeader` / `onTableHeader`, 14/700) : `Coef | CC | ET | Ratt. | Moy.`
   - Par UE : ligne `ueRowBackground` avec l'intitulé 16/700 à gauche et « 6 cr. » à droite.
   - Par ECU, **deux lignes** :
     - ligne 1 : intitulé de l'ECU 15/500, pleine largeur (jamais tronqué) ;
     - ligne 2 : grille alignée sur l'en-tête — colonnes **40 · 78 · 78 · 56 · reste** dp, écart 6 : coefficient (texte), cellule CC, cellule ET, cellule Ratt. désactivée, moyenne ECU alignée à droite (16/600 ; `nvText` si < 7 ; « — » si incomplète).
   - Message d'erreur sous la ligne concernée si besoin.
3. Barre fixe en bas (au-dessus du clavier), 3 boutons de 48 : **ABS** (contour encre) · **Effacer** (contour) · **Suivant** (plein rouge). Suivant parcourt CC → ET → ECU suivant.

**Pas de défilement horizontal** sur téléphone : c'est la disposition sur deux lignes qui fait tenir les 5 colonnes chiffrées dans 358 dp.
**Retirés de cet écran** : ligne « Enregistré… », statut/pastilles des UE, causes NV, étiquettes « En attente »/« Éliminatoire », ligne de total, légende, crédits acquis. (Ils restent visibles sur le tableau de bord et la fiche UE.)
Les moyennes ECU se recalculent **à chaque frappe**. Enregistrement local automatique et silencieux.

### 6.4 Détail d'une UE
1. Barre d'app rouge : retour + « Détail de l'UE » + icône crayon (→ saisie).
2. Intitulé `headlineSmall` + « UE · 6 crédits · Semestre 1 ».
3. Bloc statut (fond `vBg` ou `nvBg`, rayon 20) : icône 30 + « NV · Non validée » 22/700, puis 2 tuiles blanches : **Moyenne de l'UE** `11,20` · **Crédits acquis** `0 / 6`.
4. Carte « Pourquoi elle n'est pas validée » : phrase en langage simple, puis **liste des 2 conditions** avec pastille ✓/✕ :
   - « Moyenne de l'UE au moins 10 » — Remplie — moyenne 11,20
   - « Aucun ECU sous 7 » — Non remplie — Structures de données : 6,60
5. Si NV : carte d'accès au simulateur (fond **or**, texte encre) « Quelle note me faut-il ? ».
6. Liste des ECU : nom + « Coef 3 », 3 tuiles CC / ET / Moyenne (tuile moyenne en `nvBg` si < 7), ligne d'alerte si éliminatoire.

**Retirés** : formule sous chaque ECU et encadré « Calcul de la moyenne d'UE ».

Phrases types :
- NV éliminatoire : « Votre moyenne atteint 11,20, au-dessus de 10. Mais l'ECU Structures de données a 6,60 : c'est sous la note éliminatoire de 7. Une seule note sous 7 suffit pour que l'UE ne soit pas validée. »
- NV moyenne : « Aucun ECU n'est sous 7, mais la moyenne de l'UE (8,90) n'atteint pas 10. Il manque 1,10 point de moyenne. »
- V : « Moyenne de 13,00 et aucun ECU sous 7 : les deux conditions sont remplies. L'UE vous rapporte ses 4 crédits, définitivement acquis. »

### 6.5 Simulateur « note visée »
1. Barre d'app rouge : retour + « Note visée ».
2. Titre « Quelle note d'ET me faut-il ? » + « La simulation ne modifie pas vos notes. »
3. Choix de l'ECU (liste radio, cartes 64 dp, sélection = bordure 2 `primaryText` sur fond `surface`) : nom + « UE · CC 6,60 ». Seuls les ECU dont le CC est saisi.
4. Champ CC modifiable (120 × 52, bordure 2 `primaryText`) + « / 20 ».
5. « Note d'ET minimale » : 3 cartes résultat (§5.8) — Pour atteindre 7 · Pour atteindre 10 · Pour valider l'UE (+ phrase d'explication de la contrainte).

**Retiré** : encadré « Comment c'est calculé ».

### 6.6 Comprendre le LMD
Barre d'app rouge, titre « Le LMD en 6 notions », puces-sommaire (40 dp, contour), puis 6 cartes numérotées (pastille rouge 32 × 32, chiffre blanc) : UE et ECU (schéma : bloc or « UE · … · 6 crédits » contenant 2 cartes ECU blanches) · Les moyennes · Valider une UE (encadré NV « NV avec une moyenne de 11,20 : c'est possible ») · Les crédits · La capitalisation · Le rattrapage (badge « Bientôt disponible »). Pied : « Les résultats affichés sont indicatifs. En cas de doute, le relevé officiel de l'ESGIS fait foi. »

### 6.7 Changer de parcours
Barre d'app rouge « Mes parcours ». Phrase d'explication, liste radio des parcours (titre 17/700 + badge **Actif** rouge, filière, ligne « S1 : 8 / 30 crédits · S2 : … »), bouton principal **Ouvrir ce parcours**, bouton secondaire **+ Créer un autre parcours** → `showModalBottomSheet` (rayon 28) : Filière (L1 IRT seule, « Seule la L1 IRT est disponible pendant la bêta »), Année universitaire, bouton **Créer le parcours**.

---

## 7. Grand écran (web, ≥ 1024 px)

- Barre du haut rouge pleine largeur : logo sur plaque blanche + « Notes LMD » + Bêta, puce parcours (contour blanc), navigation à droite (Semestre — pilule or active, Note visée, Comprendre le LMD), bouton thème clair/sombre.
- Contenu `max-width: 1400`, padding 32, deux colonnes (`Wrap`/`Row` qui passe en colonne sous 900 px) :
  - **Gauche (320–400)** : segment S1/S2, anneau de crédits, carte moyenne, liste compacte des UE (56 dp/ligne, pastille).
  - **Droite (flexible)** : titre « Saisie des notes · Semestre 1 », barre d'outils (ABS · Effacer), **tableau sur une seule ligne par ECU** : colonnes `UE / ECU (≥260) | Coef 64 | CC 104 | ET 104 | Ratt. 88 | Moy. 96 | Statut 150`, en-tête noir, lignes UE `ueRowBackground` avec moyenne + pastille, ligne total (bordure haute 2 encre). Défilement horizontal autorisé seulement dans le conteneur du tableau si la largeur est insuffisante.
- Pas de légende ni de lignes d'explication dans le tableau.

---

## 8. Accessibilité

- Contraste ≥ 4,5:1 pour tout texte (toutes les paires ci-dessus sont vérifiées).
- Texte ≥ 14 sp ; respecter `MediaQuery.textScaler` (les intitulés passent à la ligne, rien n'est coupé).
- Cibles ≥ 48 dp.
- Statut = icône + texte, jamais la couleur seule.
- `Semantics` sur : anneau de crédits, pastilles, cartes UE, cellules (« Structures de données, ET, 6,60 » / « …, absent » / « …, erreur : La note doit être comprise entre 0 et 20 »), cellule Ratt. (« Rattrapage : bientôt disponible »), boutons icône (« Retour », « Comprendre le LMD », « Changer de parcours »).
- Messages d'erreur annoncés (`liveRegion: true`).

---

## 9. Liste d'acceptation

- [ ] Aucune couleur codée en dur dans `lib/screens/**` (tout passe par `Theme.of(context)` / `AppColors`).
- [ ] Plus aucune trace de l'ancien bleu (`#1A4F8B`, `#1B4F9C`) ni de fonds pastel bleus.
- [ ] Barre d'app rouge sur tous les écrans (rouge foncé `#8C1420` en sombre).
- [ ] Logo ESGIS sur plaque blanche à l'accueil (et sur le web).
- [ ] Indicateur de navigation et badge Bêta en or avec texte encre.
- [ ] Anneau de crédits en place sur le tableau de bord et le web ; ancienne barre segmentée supprimée.
- [ ] Les 3 compteurs du tableau de bord supprimés.
- [ ] Écran de saisie : uniquement barre d'app + tableau + barre ABS/Effacer/Suivant.
- [ ] Saisie sans défilement horizontal à 360 dp de large.
- [ ] En-tête du tableau noir, focus des cellules en rouge.
- [ ] Thème sombre complet et cohérent.
- [ ] IBM Plex Sans + chiffres tabulaires ; aucun texte < 14 sp.
- [ ] Logique de calcul inchangée ; tests existants verts ; `flutter analyze` sans erreur.
