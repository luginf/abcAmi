# abcami

Générateur de musique aléatoire au format [ABC notation](https://abcnotation.com/), écrit en Tcl/Tk.

## Lancement

```bash
wish abcami.tcl
```

Tcl/Tk doit être installé (`sudo apt install tk` sur Debian/Ubuntu).

Pour la lecture directe (bouton **Jouer**) :

```bash
sudo apt install abcmidi timidity   # ou fluidsynth à la place de timidity
```

---

## Interface

### Informations

| Champ | Description |
|---|---|
| Titre | Champ `T:` de l'en-tête ABC |
| Compositeur | Champ `C:` |

### Rythme & Structure

| Champ | Description |
|---|---|
| Tempo (BPM) | Vitesse en battements par minute |
| Tonalité | Tonique + mode de base (majeur/mineur) pour l'en-tête `K:` |
| Gamme | Type de gamme utilisé pour générer les notes (voir ci-dessous) |
| Chiffrage | Numérateur / dénominateur de mesure |
| Nb mesures | Nombre total de mesures |
| Silences (%) | Probabilité qu'une note soit remplacée par un silence |

### Gammes disponibles

| Gamme | Intervalles | Exemple en Do |
|---|---|---|
| Majeure | 0 2 4 5 7 9 11 | C D E F G A B |
| Mineure | 0 2 3 5 7 8 10 | C D Eb F G Ab Bb |
| Dorien | 0 2 3 5 7 9 10 | C D Eb F G A Bb |
| Phrygien | 0 1 3 5 7 8 10 | C Db Eb F G Ab Bb |
| Lydien | 0 2 4 6 7 9 11 | C D E F# G A B |
| Mixolydien | 0 2 4 5 7 9 10 | C D E F G A Bb |
| Pentatonique | 0 2 4 7 9 | C D E G A |
| Pentat. min. | 0 3 5 7 10 | C Eb F G Bb |
| Blues | 0 3 5 6 7 10 | C Eb F F# G Bb |
| Par tons | 0 2 4 6 8 10 | C D E F# Ab Bb |

### Répartition des durées

Cinq sliders définissent les **poids relatifs** de chaque valeur de note lors du tirage aléatoire. Actifs uniquement quand les **Motifs rythmiques** sont désactivés ou en débordement de motif.

### Tessiture & Mouvement

| Champ | Description |
|---|---|
| Octave basse / haute | Bornes de la tessiture (octave 4 = octave centrale, do central = `C`) |
| Spread | Amplitude max du saut mélodique en degrés de gamme |

### Boutons

| Bouton | Action |
|---|---|
| **Générer** | Produit un nouveau morceau |
| **Jouer** | Convertit en MIDI et lance la lecture (nécessite `abcmidi` + `timidity` ou `fluidsynth`) |
| **Copier** | Copie le code ABC dans le presse-papiers |
| **Enregistrer…** | Sauvegarde dans un fichier `.abc` |
| **Charger réglages…** | Charge un fichier `.abcami` de configuration |
| **Sauver réglages…** | Sauvegarde tous les paramètres dans un fichier `.abcami` |
| **Quitter** | Ferme l'application |

---

## Algorithme — les huit couches

Chaque couche est activable ou désactivable indépendamment.

### Couche 1 — Forme globale

Divise le morceau en **phrases** de longueur fixe, organisées selon un modèle de répétition (`AABA`, `ABAB`, `ABAC`, `ABBA`, `AAB`, `AB`, `AABB`). Les sections B jouent dans la partie haute de la tessiture pour créer un contraste.

### Couche 2 — Chaîne de Markov

Remplace la marche aléatoire brute par une **matrice de transition** entre les degrés de la gamme, encodant les règles de conduite des voix :

- VII → I (sensible → tonique) : poids très élevé
- IV → V et IV → III : résolution de la sous-dominante
- V → I : résolution de la dominante

Deux matrices distinctes (majeur / mineur). Pour les gammes non heptatoniques (pentatonique, blues, par tons), une pondération générique préférant le mouvement conjoint est utilisée à la place.

### Couche 3 — Cadences en fin de phrase

À la dernière mesure de chaque phrase, force une **cadence V→I** :

- L'avant-dernière note est contrainte à la dominante (degré de la quinte juste au-dessus de la tonique, calculé automatiquement quelle que soit la gamme)
- La dernière note est contrainte à la tonique (degré 0)

### Couche 4 — Rythme hiérarchique

Modifie les poids de durée selon la force de la pulsation :

| Force | Exemple (4/4) | Effet |
|---|---|---|
| Fort | Temps 1, 3 | Notes longues favorisées (×2 à ×3) |
| Moyen | Temps 3 en 4/4 | Légère préférence pour les notes longues |
| Faible | Temps 2, 4 | Notes courtes favorisées (×2 pour croches) |

Fonctionne pour 2/4, 3/4, 4/4, 6/8, 9/8, 12/8.

### Couche 5 — Arc mélodique

Découpe le morceau en **zones directionnelles** avant de générer la première note :

| Contour | Description |
|---|---|
| **Arche** | Montée (30 %) → Sommet (35 %) → Descente (35 %) |
| **Montée** | Ascension sur 75 % du morceau, retombée finale |
| **Descente** | Descente dès le début |
| **Vague** | Alternance montée/descente toutes les 25 % |

La direction biaise la sélection de la note suivante :

- **Avec Markov** : poids × 2,5 dans la direction voulue, × 0,4 en sens inverse ; l'occurrence la plus proche dans la tessiture est préférée si elle va dans le bon sens.
- **Sans Markov** : le delta de la marche est contraint positif (montée) ou négatif (descente).

### Couche 6 — Motifs rythmiques

Au lieu de choisir les durées note par note, un **patron rythmique prédéfini** est tiré pour chaque mesure, adapté au chiffrage. Exemples en 4/4 :

| Patron | Valeurs (en croches) | Résultat |
|---|---|---|
| Régulier | `2 2 2 2` | ♩ ♩ ♩ ♩ |
| Sautillant | `2 1 1 2 2` | ♩ ♪♪ ♩ ♩ |
| Pointé | `3 1 2 2` | ♩. ♪ ♩ ♩ |
| Balancé | `3 1 3 1` | ♩. ♪ ♩. ♪ |
| Tenu | `4 2 2` | 𝅗𝅥 ♩ ♩ |

12 patrons pour 4/4, 10 pour 3/4 et 6/8, 6 pour 2/4, 5 pour 9/8 et 12/8.

### Couche 7 — Répétition du motif mélodique

Au début de la première phrase A, les notes et durées de la mesure d'ouverture sont **mémorisées comme motif**. Ce motif est rejoué au début de chaque phrase A ultérieure, avec transposition d'octave relative préservée. Donne une cohérence thématique au morceau.

### Couche 8 — Variations sur les reprises

Lors de la deuxième occurrence et au-delà d'une phrase :

- Avec 20 % de probabilité par note : le degré rejoué est décalé de ±1
- Avec 15 % de probabilité par note générée librement : légère altération du degré
- Le motif rythmique peut être différent de la première occurrence

Crée une impression de développement plutôt que de répétition mécanique.

---

## Persistance des réglages

Les fichiers `.abcami` sont du Tcl valide : chaque ligne est `set cfg(paramètre) valeur`. Ils peuvent être édités manuellement. Charger un fichier applique immédiatement tous les paramètres.

---

## Utiliser le code ABC généré

- **Éditeur en ligne** : [abcjs editor](https://www.abcjs.net/abcjs-editor.html) — partition + lecture audio
- **Partition PDF** :

```bash
abcm2ps morceau.abc -O morceau.ps && ps2pdf morceau.ps
```

- **MIDI** :

```bash
abc2midi morceau.abc -o morceau.mid
timidity morceau.mid
```

---

## Format ABC — rappel des durées (avec `L:1/8`)

| Suffixe ABC | Valeur | Nom |
|---|---|---|
| `/2` | double-croche | ♬ |
| _(rien)_ | croche | ♪ |
| `2` | noire | ♩ |
| `3` | noire pointée | ♩. |
| `4` | blanche | 𝅗𝅥 |
| `8` | ronde | 𝅝 |

**Octaves** : majuscules = octave 4 (do central = `C`), minuscules = octave 5, `C,` = octave 3, `c'` = octave 6.

**Altérations** (si non comprises dans la tonalité) : `^` = dièse, `_` = bémol, `=` = bécarre.
