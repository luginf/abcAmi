# abcAmi

Random music generator in [ABC notation](https://abcnotation.com/) format, written in Tcl/Tk.

## Running

```bash
wish abcami.tcl
```

Tcl/Tk must be installed (`sudo apt install tk` on Debian/Ubuntu).

For direct playback (the **Play** button):

```bash
sudo apt install abcmidi timidity   # or fluidsynth instead of timidity
```

---

## Interface

### Info

| Field | Description |
|---|---|
| Title | Sets the `T:` field in the ABC header |
| Composer | Sets the `C:` field |

### Rhythm & Structure

| Field | Description |
|---|---|
| Tempo (BPM) | Speed in beats per minute |
| Key | Root note + base mode (major/minor) for the `K:` header |
| Scale | Scale type used to generate notes (see below) |
| Time sig. | Numerator / denominator |
| Bars | Total number of bars to generate |
| Rests (%) | Probability that a note is replaced by a rest |

### Available scales

| Scale | Intervals | Example in C |
|---|---|---|
| Major | 0 2 4 5 7 9 11 | C D E F G A B |
| Minor | 0 2 3 5 7 8 10 | C D Eb F G Ab Bb |
| Dorian | 0 2 3 5 7 9 10 | C D Eb F G A Bb |
| Phrygian | 0 1 3 5 7 8 10 | C Db Eb F G Ab Bb |
| Lydian | 0 2 4 6 7 9 11 | C D E F# G A B |
| Mixolydian | 0 2 4 5 7 9 10 | C D E F G A Bb |
| Pentatonic | 0 2 4 7 9 | C D E G A |
| Minor pent. | 0 3 5 7 10 | C Eb F G Bb |
| Blues | 0 3 5 6 7 10 | C Eb F F# G Bb |
| Whole tone | 0 2 4 6 8 10 | C D E F# Ab Bb |

### Note duration weights

Five sliders set the **relative weights** of each note value during random selection. They are active only when **Rhythmic motifs** is disabled, or as a fallback when a motif runs out.

### Range & Motion

| Field | Description |
|---|---|
| Low / High octave | Pitch range boundaries (octave 4 = middle octave, middle C = `C`) |
| Spread | Maximum melodic step size in scale degrees |

### Buttons

| Button | Action |
|---|---|
| **Generate** | Produces a new piece |
| **Play** | Converts to MIDI and starts playback (requires `abcmidi` + `timidity` or `fluidsynth`) |
| **Copy** | Copies the ABC code to the clipboard |
| **Save…** | Saves to a `.abc` file |
| **Load settings…** | Loads a `.abcami` configuration file |
| **Save settings…** | Saves all parameters to a `.abcami` file |
| **Quit** | Closes the application |

---

## Algorithm — eight layers

Each layer can be enabled or disabled independently.

### Layer 1 — Global form

Divides the piece into **phrases** of fixed length, arranged according to a repetition pattern (`AABA`, `ABAB`, `ABAC`, `ABBA`, `AAB`, `AB`, `AABB`). B sections play in the upper part of the pitch range to create contrast.

### Layer 2 — Markov chain

Replaces pure random walking with a **transition matrix** between scale degrees, encoding standard voice-leading rules:

- VII → I (leading tone → tonic): very high weight
- IV → V and IV → III: subdominant resolution
- V → I: dominant resolution

Two separate matrices (major / minor). For non-heptatonic scales (pentatonic, blues, whole tone), a generic weight distribution favouring stepwise motion is used instead.

### Layer 3 — Phrase-end cadences

At the last bar of each phrase, forces a **V→I cadence**:

- The penultimate note is constrained to the dominant (the degree closest to a perfect fifth above the tonic, computed automatically for any scale)
- The last note is constrained to the tonic (degree 0)

### Layer 4 — Hierarchical rhythm

Adjusts note duration weights according to beat strength:

| Strength | Example (4/4) | Effect |
|---|---|---|
| Strong | Beats 1, 3 | Longer notes favoured (×2 to ×3) |
| Medium | Beat 3 in 4/4 | Slight preference for longer notes |
| Weak | Beats 2, 4 | Shorter notes favoured (×2 for eighth notes) |

Works for 2/4, 3/4, 4/4, 6/8, 9/8, 12/8.

### Layer 5 — Melodic arc

Divides the piece into **directional zones** before generating the first note:

| Shape | Description |
|---|---|
| **Arch** | Rise (30%) → Peak (35%) → Fall (35%) |
| **Ascent** | Climbs over 75% of the piece, then falls back |
| **Descent** | Falls from the start |
| **Wave** | Alternates up/down every 25% of bars |

Direction biases note selection:

- **With Markov**: transition weights ×2.5 in the desired direction, ×0.4 in the opposite; the nearest occurrence in the pitch range is preferred when it moves the right way.
- **Without Markov**: the random-walk delta is forced positive (up) or negative (down).

### Layer 6 — Rhythmic motifs

Instead of choosing note durations one by one, a **pre-defined rhythmic pattern** is drawn for each bar, matched to the current time signature. Examples in 4/4:

| Pattern | Values (in eighth notes) | Result |
|---|---|---|
| Regular | `2 2 2 2` | ♩ ♩ ♩ ♩ |
| Skipping | `2 1 1 2 2` | ♩ ♪♪ ♩ ♩ |
| Dotted | `3 1 2 2` | ♩. ♪ ♩ ♩ |
| Swung | `3 1 3 1` | ♩. ♪ ♩. ♪ |
| Sustained | `4 2 2` | 𝅗𝅥 ♩ ♩ |

12 patterns for 4/4, 10 for 3/4 and 6/8, 6 for 2/4, 5 for 9/8 and 12/8.

### Layer 7 — Melodic motif repetition

At the start of the first A phrase, the notes and durations of the opening bar are **stored as a motif**. This motif is replayed at the start of each subsequent A phrase, with relative octave transposition preserved. Gives the piece thematic coherence.

### Layer 8 — Variations on repeats

On the second and later occurrences of a phrase:

- 20% chance per note: the replayed degree is shifted by ±1
- 15% chance per freely generated note: slight pitch alteration
- The rhythmic motif may differ from the first occurrence

Creates a sense of development rather than mechanical repetition.

---

## Settings persistence

`.abcami` files are valid Tcl: each line is `set cfg(parameter) value`. They can be edited by hand. Loading a file applies all parameters immediately.

---

## Using the generated ABC code

- **Online editor**: [abcjs editor](https://www.abcjs.net/abcjs-editor.html) — score display + audio playback
- **PDF score**:

```bash
abcm2ps piece.abc -O piece.ps && ps2pdf piece.ps
```

- **MIDI**:

```bash
abc2midi piece.abc -o piece.mid
timidity piece.mid
```

---

## ABC format — duration reference (with `L:1/8`)

| ABC suffix | Value | Name |
|---|---|---|
| `/2` | sixteenth note | ♬ |
| _(none)_ | eighth note | ♪ |
| `2` | quarter note | ♩ |
| `3` | dotted quarter | ♩. |
| `4` | half note | 𝅗𝅥 |
| `8` | whole note | 𝅝 |

**Octaves**: uppercase = octave 4 (middle C = `C`), lowercase = octave 5, `C,` = octave 3, `c'` = octave 6.

**Accidentals** (when not implied by the key signature): `^` = sharp, `_` = flat, `=` = natural.
