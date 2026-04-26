#!/usr/bin/env wish
# abcami - Générateur de musique au format ABC

package require Tk

# ═══════════════════════════════════════════════════════════════════════════════
# CONSTANTES
# ═══════════════════════════════════════════════════════════════════════════════

set CHROMATIC {C ^C D ^D E F ^F G ^G A ^A B}

# Intervalles (demi-tons depuis la tonique) pour chaque type de gamme
array set SCALE_INTERVALS {
    major            {0 2 4 5 7 9 11}
    minor            {0 2 3 5 7 8 10}
    dorian           {0 2 3 5 7 9 10}
    phrygian         {0 1 3 5 7 8 10}
    lydian           {0 2 4 6 7 9 11}
    mixolydian       {0 2 4 5 7 9 10}
    pentatonic_major {0 2 4 7 9}
    pentatonic_minor {0 3 5 7 10}
    blues            {0 3 5 6 7 10}
    whole_tone       {0 2 4 6 8 10}
}

# Nom affiché → clé dans SCALE_INTERVALS
array set SCALE_TYPE_MAP {
    "Majeure"      major
    "Mineure"      minor
    "Dorien"       dorian
    "Phrygien"     phrygian
    "Lydien"       lydian
    "Mixolydien"   mixolydian
    "Pentatonique" pentatonic_major
    "Pentat. min." pentatonic_minor
    "Blues"        blues
    "Par tons"     whole_tone
}

# Suffixe ABC pour le champ K: selon le type de gamme
array set SCALE_ABC_SUFFIX {
    "Majeure"      ""
    "Mineure"      "m"
    "Dorien"       "dor"
    "Phrygien"     "phr"
    "Lydien"       "lyd"
    "Mixolydien"   "mix"
    "Pentatonique" ""
    "Pentat. min." "m"
    "Blues"        "m"
    "Par tons"     ""
}

set ALL_KEYS {
    "C maj"  "G maj"  "D maj"  "A maj"  "E maj"  "B maj"  "F# maj" "C# maj"
    "F maj"  "Bb maj" "Eb maj" "Ab maj" "Db maj" "Gb maj" "Cb maj"
    "A min"  "E min"  "B min"  "F# min" "C# min" "G# min" "D# min" "A# min"
    "D min"  "G min"  "C min"  "F min"  "Bb min" "Eb min" "Ab min"
}

set SCALE_TYPES {
    "Majeure" "Mineure" "Dorien" "Phrygien" "Lydien" "Mixolydien"
    "Pentatonique" "Pentat. min." "Blues" "Par tons"
}

# Matrices de Markov — transition entre degrés 0-6 (gammes à 7 notes)
# Ligne i = depuis le degré i, colonne j = poids vers le degré j
set MARKOV_MAJOR {
    { 0 10 15  5 12  5  3}
    { 8  0 12 18  6 12  3}
    {12  8  0 12  8  5  2}
    { 8  8  8  0 18  5  2}
    {18  5 10  5  0  5  8}
    { 5 12  8  8 12  0  2}
    {25  5  5  3  5  2  0}
}
set MARKOV_MINOR {
    { 0  8 10  5 12  5  8}
    { 5  0 10 14  5  8  5}
    {12  5  0 10  8  8  2}
    { 8  8  5  0 15  5  3}
    {15  5  5  5  0  5 12}
    { 5  8  8  8 12  0  3}
    {22  3  5  3  5  2  0}
}

# Durées : valeurs en noires, symboles ABC (L=1/8)
set DUR_VALS  {4.0  2.0  1.0  0.5  0.25}
set DUR_SYMS  {8    4    2    {}   /2}

# Motifs rythmiques — durées en nombre de croches par note
set MOTIFS_8  {
    {2 2 2 2}    {2 1 1 2 2}  {3 1 2 2}    {2 2 3 1}
    {4 2 2}      {2 2 4}      {1 1 2 2 2}  {4 1 1 2}
    {2 3 1 2}    {3 1 3 1}    {1 1 4 2}    {2 2 1 1 2}
}
set MOTIFS_6  {
    {2 2 2}      {3 1 2}      {2 3 1}      {4 2}
    {2 4}        {1 1 2 2}    {2 2 1 1}    {3 3}
    {1 1 1 1 2}  {2 1 1 2}
}
set MOTIFS_4  { {2 2}  {1 1 2}  {2 1 1}  {4}  {3 1}  {1 3} }
set MOTIFS_9  { {3 3 3}  {3 2 1 3}  {2 1 3 3}  {3 3 2 1}  {3 1 2 3} }
set MOTIFS_12 { {3 3 3 3}  {3 1 2 3 3}  {4 2 3 3}  {3 3 4 2}  {2 1 3 2 1 3} }

# ═══════════════════════════════════════════════════════════════════════════════
# CONFIGURATION
# ═══════════════════════════════════════════════════════════════════════════════

set cfg(title)      "composition-[clock format [clock seconds] -format %Y-%m-%d]"
set cfg(composer)   "abcami"
set cfg(tempo)      120
set cfg(key)        "C maj"
set cfg(scale_type) "Majeure"
set cfg(meter_num)  4
set cfg(meter_den)  4
set cfg(measures)   16
set cfg(octave_low) 4
set cfg(octave_hi)  5
set cfg(spread)     3
set cfg(w_ronde)    5
set cfg(w_blanche)  20
set cfg(w_noire)    50
set cfg(w_croche)   20
set cfg(w_double)   5
set cfg(rest_pct)   10

set cfg(use_markov)       1
set cfg(use_form)         1
set cfg(use_cadence)      1
set cfg(use_hrhythm)      1
set cfg(use_arc)          1
set cfg(use_motifs)       1
set cfg(use_motif_repeat) 1
set cfg(use_variation)    1
set cfg(form_pattern)     "AABA"
set cfg(phrase_len)       4
set cfg(arc_shape)        "Arche"

set abc_output   ""
set melodic_motif {}   ;# motif mélodique capturé (couche 7)

# ═══════════════════════════════════════════════════════════════════════════════
# UTILITAIRES MUSICAUX
# ═══════════════════════════════════════════════════════════════════════════════

proc key_scale {} {
    global cfg CHROMATIC SCALE_INTERVALS SCALE_TYPE_MAP
    set root     [lindex [split $cfg(key) " "] 0]
    set root_idx [lsearch $CHROMATIC $root]
    if {$root_idx < 0} { set root_idx 0 }
    set imode $SCALE_TYPE_MAP($cfg(scale_type))
    set scale {}
    foreach iv $SCALE_INTERVALS($imode) {
        lappend scale [lindex $CHROMATIC [expr {($root_idx + $iv) % 12}]]
    }
    return $scale
}

proc key_to_abc {} {
    global cfg SCALE_ABC_SUFFIX
    set root [lindex [split $cfg(key) " "] 0]
    return "${root}$SCALE_ABC_SUFFIX($cfg(scale_type))"
}

proc key_mode {} {
    global cfg
    return $cfg(scale_type)
}

proc note_to_abc {note octave} {
    if {$octave <= 3} {
        return "${note}[string repeat , [expr {4 - $octave}]]"
    } elseif {$octave == 4} {
        return $note
    } elseif {$octave == 5} {
        return [string tolower $note]
    } else {
        return "[string tolower $note][string repeat ' [expr {$octave - 5}]]"
    }
}

proc weighted_idx {weights} {
    set total 0.0
    foreach w $weights { set total [expr {$total + $w}] }
    if {$total <= 0} { return 0 }
    set r [expr {rand() * $total}]
    set cum 0.0
    set i 0
    foreach w $weights {
        set cum [expr {$cum + $w}]
        if {$r <= $cum} { return $i }
        incr i
    }
    return [expr {[llength $weights] - 1}]
}

# Trouve le degré de la gamme le plus proche de la quinte juste (7 demi-tons)
# au-dessus de la tonique → sert de dominante pour la cadence.
proc cadence_dominant_degree {scale} {
    global CHROMATIC
    set root_idx [lsearch $CHROMATIC [lindex $scale 0]]
    set target   [expr {($root_idx + 7) % 12}]
    set slen     [llength $scale]
    set best_d   0
    set best_dist 12
    for {set d 0} {$d < $slen} {incr d} {
        set idx  [lsearch $CHROMATIC [lindex $scale $d]]
        set dist [expr {abs($idx - $target)}]
        set dist [expr {min($dist, 12 - $dist)}]
        if {$dist < $best_dist} { set best_dist $dist; set best_d $d }
    }
    return $best_d
}

# ═══════════════════════════════════════════════════════════════════════════════
# COUCHE 1 — FORME GLOBALE
# ═══════════════════════════════════════════════════════════════════════════════

proc plan_form {n_measures phrase_len form_pattern} {
    set chars   [split $form_pattern ""]
    set pat_len [llength $chars]
    set result  {}
    set bar     0
    set ph      0
    array set type_seen {}

    while {$bar < $n_measures} {
        set ptype    [lindex $chars [expr {$ph % $pat_len}]]
        set ph_end   [expr {min($n_measures, $bar + $phrase_len)}]
        set actual   [expr {$ph_end - $bar}]
        set is_first [expr {![info exists type_seen($ptype)]}]
        set type_seen($ptype) 1

        for {set b 0} {$b < $actual} {incr b} {
            # {type pos_in_phrase phrase_len is_phrase_end is_first_occurrence}
            lappend result [list $ptype $b $actual [expr {$b == $actual - 1}] $is_first]
        }
        set bar $ph_end
        incr ph
    }
    return $result
}

# ═══════════════════════════════════════════════════════════════════════════════
# COUCHE 5 — ARC MÉLODIQUE
# ═══════════════════════════════════════════════════════════════════════════════

proc bar_direction {bar n_measures shape} {
    if {$bar >= $n_measures - 1} { return "cadence" }
    set pos [expr {double($bar) / ($n_measures - 1)}]
    switch $shape {
        "Arche"    {
            if     {$pos < 0.30} { return "up"   } \
            elseif {$pos < 0.65} { return "peak" } \
            else                  { return "down" }
        }
        "Montée"   { return [expr {$pos < 0.75 ? "up"   : "down"}] }
        "Descente" { return [expr {$pos < 0.75 ? "down" : "cadence"}] }
        "Vague"    { return [expr {int($pos * 4) % 2 == 0 ? "up" : "down"}] }
        default    { return "free" }
    }
}

# ═══════════════════════════════════════════════════════════════════════════════
# COUCHE 6 — MOTIFS RYTHMIQUES
# ═══════════════════════════════════════════════════════════════════════════════

proc pick_motif {bar_eighths} {
    global MOTIFS_8 MOTIFS_6 MOTIFS_4 MOTIFS_9 MOTIFS_12
    switch $bar_eighths {
        8  { set pool $MOTIFS_8  }
        6  { set pool $MOTIFS_6  }
        4  { set pool $MOTIFS_4  }
        9  { set pool $MOTIFS_9  }
        12 { set pool $MOTIFS_12 }
        default {
            return [lrepeat [expr {max(1, $bar_eighths / 2)}] 2]
        }
    }
    return [lindex $pool [expr {int(rand() * [llength $pool])}]]
}

proc eighths_to_sym {n} {
    switch $n {
        1 { return ""  }   2 { return "2" }   3 { return "3" }
        4 { return "4" }   6 { return "6" }   8 { return "8" }
        default { return "2" }
    }
}

# ═══════════════════════════════════════════════════════════════════════════════
# COUCHE 2 — CHAÎNE DE MARKOV (avec biais directionnel de l'arc)
# ═══════════════════════════════════════════════════════════════════════════════

proc next_note {cur_deg cur_oct slen oct_low oct_hi spread mode use_markov \
                {direction "free"}} {
    global MARKOV_MAJOR MARKOV_MINOR

    if {!$use_markov} {
        if {$direction eq "up"} {
            set delta [expr {int(rand() * $spread) + 1}]
        } elseif {$direction eq "down"} {
            set delta [expr {-(int(rand() * $spread) + 1)}]
        } else {
            set delta [expr {int(round((rand()*2.0 - 1.0) * $spread))}]
        }
        set raw [expr {$cur_deg + $delta}]
        set new_oct $cur_oct
        while {$raw < 0}      { incr new_oct -1; set raw [expr {$raw + $slen}] }
        while {$raw >= $slen} { incr new_oct  1; set raw [expr {$raw - $slen}] }
        set new_oct [expr {max($oct_low, min($oct_hi, $new_oct))}]
        return [list $raw $new_oct]
    }

    # Clamp défensif : cur_deg doit toujours être dans 0..slen-1
    set cur_deg [expr {max(0, min($slen - 1, $cur_deg))}]

    # Sélection du degré cible —————————————————————————————————————————————————
    if {$slen == 7} {
        # Gamme à 7 notes : utiliser la matrice Markov
        # On évite expr{ternaire} qui peut mal interpréter les listes Tcl
        set use_minor [expr {$mode eq "Mineure" || $mode eq "Pentat. min." || $mode eq "Blues"}]
        if {$use_minor} {
            set row [lindex $MARKOV_MINOR $cur_deg]
        } else {
            set row [lindex $MARKOV_MAJOR $cur_deg]
        }
    } else {
        # Gamme non heptatonique : préférence pour le mouvement conjoint
        set row {}
        for {set j 0} {$j < $slen} {incr j} {
            set d [expr {abs($j - $cur_deg)}]
            lappend row [lindex {2 20 12 6 3 2 2} [expr {min($d, 6)}]]
        }
    }

    # Biais directionnel sur les poids
    if {$direction eq "up" || $direction eq "down"} {
        set biased {}
        for {set j 0} {$j < $slen} {incr j} {
            set w [lindex $row $j]
            if {$w eq ""} { set w 1 }   ;# garde-fou si la ligne est trop courte
            if {$direction eq "up"} {
                if     {$j > $cur_deg} { set w [expr {$w * 2.5}] } \
                elseif {$j < $cur_deg} { set w [expr {$w * 0.4}] }
            } else {
                if     {$j < $cur_deg} { set w [expr {$w * 2.5}] } \
                elseif {$j > $cur_deg} { set w [expr {$w * 0.4}] }
            }
            lappend biased $w
        }
        set target [weighted_idx $biased]
    } else {
        set target [weighted_idx $row]
    }

    # Recherche de la position absolue la plus proche, favorisant la direction
    set cur_abs    [expr {($cur_oct - $oct_low) * $slen + $cur_deg}]
    set best_abs   -1
    set best_score 9999.0
    for {set o $oct_low} {$o <= $oct_hi} {incr o} {
        set abs  [expr {($o - $oct_low) * $slen + $target}]
        set dist [expr {abs($abs - $cur_abs)}]
        if {$dist > $spread} continue
        set dlt   [expr {$abs - $cur_abs}]
        set score [expr {double($dist)}]
        if     {$direction eq "up"   && $dlt > 0} { set score [expr {$score * 0.4}] } \
        elseif {$direction eq "up"   && $dlt < 0} { set score [expr {$score * 2.5}] } \
        elseif {$direction eq "down" && $dlt < 0} { set score [expr {$score * 0.4}] } \
        elseif {$direction eq "down" && $dlt > 0} { set score [expr {$score * 2.5}] }
        if {$score < $best_score} { set best_score $score; set best_abs $abs }
    }
    if {$best_abs < 0} {
        set best_score 9999.0
        for {set o $oct_low} {$o <= $oct_hi} {incr o} {
            set abs  [expr {($o - $oct_low) * $slen + $target}]
            set dist [expr {double(abs($abs - $cur_abs))}]
            if {$dist < $best_score} { set best_score $dist; set best_abs $abs }
        }
    }
    if {$best_abs < 0} { set best_abs $cur_abs }

    return [list [expr {$best_abs % $slen}] \
                 [expr {$oct_low + int($best_abs / $slen)}]]
}

# ═══════════════════════════════════════════════════════════════════════════════
# COUCHE 4 — RYTHME HIÉRARCHIQUE
# ═══════════════════════════════════════════════════════════════════════════════

proc beat_strength {pos_qn meter_num meter_den} {
    set qn_per_beat [expr {4.0 / $meter_den}]
    set beat [expr {int($pos_qn / $qn_per_beat + 0.001)}]
    switch $meter_num {
        2  { return [lindex {3 1}                     [expr {$beat % 2}]]  }
        3  { return [lindex {3 1 1}                   [expr {$beat % 3}]]  }
        4  { return [lindex {3 1 2 1}                 [expr {$beat % 4}]]  }
        6  { return [lindex {3 1 1 2 1 1}             [expr {$beat % 6}]]  }
        9  { return [lindex {3 1 1 2 1 1 2 1 1}       [expr {$beat % 9}]]  }
        12 { return [lindex {3 1 1 2 1 1 2 1 1 2 1 1} [expr {$beat % 12}]] }
        default { return [expr {$beat == 0 ? 3 : 1}] }
    }
}

proc modulate_weights {dur_vals base_weights strength} {
    set result {}
    foreach dv $dur_vals bw $base_weights {
        set w $bw
        if {$strength == 3} {
            if     {$dv >= 2.0} { set w [expr {$bw * 3.0}] } \
            elseif {$dv >= 1.0} { set w [expr {$bw * 2.0}] } \
            else                { set w [expr {$bw / 3.0}]  }
        } elseif {$strength == 1} {
            if     {$dv <= 0.5} { set w [expr {$bw * 2.0}] } \
            elseif {$dv >= 2.0} { set w [expr {$bw / 3.0}] }
        }
        lappend result [expr {$w < 0.1 ? 0.1 : $w}]
    }
    return $result
}

# ═══════════════════════════════════════════════════════════════════════════════
# GÉNÉRATEUR PRINCIPAL
# ═══════════════════════════════════════════════════════════════════════════════

proc generate_abc {} {
    global cfg abc_output DUR_VALS DUR_SYMS melodic_motif

    set scale       [key_scale]
    set abc_key     [key_to_abc]
    set mode        [key_mode]
    set slen        [llength $scale]
    set bpb         [expr {double($cfg(meter_num)) / $cfg(meter_den) * 4.0}]
    set bar_eighths [expr {int(round($bpb * 2))}]
    set cadence_v   [cadence_dominant_degree $scale]

    set base_w [list $cfg(w_ronde) $cfg(w_blanche) $cfg(w_noire) \
                     $cfg(w_croche) $cfg(w_double)]

    # Couche 1 : plan de forme
    if {$cfg(use_form)} {
        set form [plan_form $cfg(measures) $cfg(phrase_len) $cfg(form_pattern)]
    } else {
        set form {}
        for {set i 0} {$i < $cfg(measures)} {incr i} {
            lappend form [list A $i 99 0 1]
        }
    }

    set cur_oct [expr {($cfg(octave_low) + $cfg(octave_hi)) / 2}]
    set cur_deg 0
    set melodic_motif {}
    set lines {}
    set lbuf  ""
    set bpl   0

    for {set bar 0} {$bar < $cfg(measures)} {incr bar} {
        lassign [lindex $form $bar] ptype pos_in_ph ph_len is_ph_end is_first

        # Couche 5 : direction de l'arc
        set direction "free"
        if {$cfg(use_arc)} {
            set direction [bar_direction $bar $cfg(measures) $cfg(arc_shape)]
        }

        # Section B : tessiture haute
        set oct_lo $cfg(octave_low)
        set oct_hi $cfg(octave_hi)
        if {$ptype eq "B" && $cfg(use_form) && $oct_lo < $oct_hi} {
            set oct_lo [expr {$oct_lo + 1}]
        }

        # Couche 6 : motif rythmique
        set motif {}
        if {$cfg(use_motifs)} {
            # Couche 8 : variation — motif différent sur les reprises
            if {$cfg(use_variation) && !$is_first && rand() < 0.25} {
                set motif [pick_motif $bar_eighths]
            } else {
                set motif [pick_motif $bar_eighths]
            }
        }

        # Couche 7 : répétition / capture du motif mélodique
        set capturing [expr {$cfg(use_motif_repeat) && $is_first  && $ptype eq "A" && $pos_in_ph == 0}]
        set replaying [expr {$cfg(use_motif_repeat) && !$is_first && $ptype eq "A" && $pos_in_ph == 0 && [llength $melodic_motif] > 0}]
        set cap_buf {}

        set bar_str   ""
        set bar_beats 0.0
        set slot      0

        while {$bar_beats < $bpb - 0.001} {

            # ── Durée ────────────────────────────────────────────────────────
            if {$replaying && $slot < [llength $melodic_motif]} {
                # Rejouer la durée stockée
                set entry  [lindex $melodic_motif $slot]
                set d_sym  [lindex $entry 2]
                set eighths [expr {$d_sym eq "" ? 1 : ($d_sym eq "/2" ? 0 : int($d_sym))}]
                set d_val  [expr {$eighths < 1 ? 0.25 : $eighths / 2.0}]
                # Si d_val dépasse le reste, on arrête
                if {$d_val > $bpb - $bar_beats + 0.001} break
            } elseif {[llength $motif] > 0 && $slot < [llength $motif]} {
                set eighths [lindex $motif $slot]
                set d_val   [expr {$eighths / 2.0}]
                set d_sym   [eighths_to_sym $eighths]
            } else {
                set remaining [expr {$bpb - $bar_beats}]
                set vvals {}; set vsyms {}; set vwts {}
                foreach dv $DUR_VALS ds $DUR_SYMS bw $base_w {
                    if {$dv <= $remaining + 0.001} {
                        lappend vvals $dv; lappend vsyms $ds; lappend vwts $bw
                    }
                }
                if {[llength $vvals] == 0} break
                if {$cfg(use_hrhythm)} {
                    set str [beat_strength $bar_beats $cfg(meter_num) $cfg(meter_den)]
                    set vwts [modulate_weights $vvals $vwts $str]
                }
                set idx   [weighted_idx $vwts]
                set d_val [lindex $vvals $idx]
                set d_sym [lindex $vsyms $idx]
            }

            set beats_after [expr {$bpb - $bar_beats - $d_val}]

            # ── Couche 3 : cadence V→I ───────────────────────────────────────
            set forced_deg -1
            if {$is_ph_end && $cfg(use_cadence)} {
                if     {$beats_after < 0.001} { set forced_deg 0         } \
                elseif {$beats_after < 1.5}   { set forced_deg $cadence_v }
            }

            # ── Hauteur ──────────────────────────────────────────────────────
            set emit_rest 0
            set new_deg   -1

            if {$forced_deg < 0 && rand()*100 < $cfg(rest_pct)} {
                set emit_rest 1
                if {$capturing} { lappend cap_buf [list -1 0 $d_sym] }
            } elseif {$forced_deg >= 0} {
                set new_deg $forced_deg
                set new_oct $cur_oct
            } elseif {$replaying && $slot < [llength $melodic_motif]} {
                # Couche 7 : rejouer le degré stocké
                set entry   [lindex $melodic_motif $slot]
                set new_deg [lindex $entry 0]
                if {$new_deg < 0} {
                    # Silence capturé dans le motif → rejouer comme silence
                    set emit_rest 1
                } else {
                    set oct_off [lindex $entry 1]
                    set new_oct [expr {max($oct_lo, min($oct_hi, $cur_oct + $oct_off))}]
                    # Couche 8 : variation légère sur le degré rejoué
                    if {$cfg(use_variation) && rand() < 0.2} {
                        set shift [expr {rand() < 0.5 ? 1 : -1}]
                        set new_deg [expr {max(0, min($slen-1, $new_deg + $shift))}]
                    }
                }
            } else {
                # Couches 2+5 : Markov biaisé par l'arc
                lassign [next_note $cur_deg $cur_oct $slen \
                             $oct_lo $oct_hi $cfg(spread) \
                             $mode $cfg(use_markov) $direction] \
                    new_deg new_oct
                # Couche 8 : variation sur les reprises
                if {$cfg(use_variation) && !$is_first && rand() < 0.15} {
                    set shift [expr {rand() < 0.5 ? 1 : -1}]
                    set new_deg [expr {max(0, min($slen-1, $new_deg + $shift))}]
                }
            }

            if {$emit_rest} {
                append bar_str "z${d_sym} "
            } else {
                set note_name [lindex $scale $new_deg]
                set abc_n     [note_to_abc $note_name $new_oct]
                append bar_str "${abc_n}${d_sym} "
                if {$capturing} {
                    lappend cap_buf [list $new_deg [expr {$new_oct - $cur_oct}] $d_sym]
                }
                set cur_deg $new_deg
                set cur_oct $new_oct
            }

            set bar_beats [expr {$bar_beats + $d_val}]
            incr slot
        }

        if {$capturing && [llength $cap_buf] > 0} {
            set melodic_motif $cap_buf
        }

        append lbuf "| $bar_str"
        incr bpl
        if {$bpl >= 4} {
            lappend lines $lbuf
            set lbuf ""
            set bpl 0
        }
    }
    if {$lbuf ne ""} { lappend lines $lbuf }

    set abc "X:1\nT:$cfg(title)\nC:$cfg(composer)\n"
    append abc "M:$cfg(meter_num)/$cfg(meter_den)\nL:1/8\n"
    append abc "Q:1/4=$cfg(tempo)\nK:$abc_key\n"
    foreach l $lines { append abc "$l\n" }
    append abc "|\n"

    set abc_output $abc
    .out.txt delete 1.0 end
    .out.txt insert end $abc
}

# ═══════════════════════════════════════════════════════════════════════════════
# LECTURE, FICHIER, PRESSE-PAPIERS, RÉGLAGES
# ═══════════════════════════════════════════════════════════════════════════════

proc widget_content {} {
    string trim [.out.txt get 1.0 end-1c]
}

proc play_abc {} {
    set content [widget_content]
    if {$content eq ""} {
        tk_messageBox -message "Aucun code ABC dans le champ." -type ok -icon warning
        return
    }
    set f_abc /tmp/abcami_[pid].abc
    set f_mid /tmp/abcami_[pid].mid

    set fh [open $f_abc w]
    puts $fh $content
    close $fh

    # abc2midi écrit sur stderr même en cas de succès (exit 0) →
    # Tcl lève une erreur. On ignore le code retour et on vérifie le fichier.
    catch {exec abc2midi $f_abc -o $f_mid}

    if {![file exists $f_mid] || [file size $f_mid] == 0} {
        tk_messageBox \
            -message "Impossible de créer le fichier MIDI.\nVérifiez : sudo apt install abcmidi" \
            -type ok -icon error
        return
    }

    # Lancer timidity avec interface graphique GTK (-ig), Tk (-ik) en repli
    set tpath [auto_execok timidity]
    if {$tpath ne ""} {
        foreach iface {-ig -ik -id} {
            if {![catch {exec {*}$tpath $iface $f_mid &}]} { return }
        }
        return
    }

    # Repli : fluidsynth
    set fpath [auto_execok fluidsynth]
    if {$fpath ne ""} {
        catch {exec {*}$fpath $f_mid &}
        return
    }

    tk_messageBox \
        -message "Fichier MIDI créé : $f_mid\n\nAucun lecteur trouvé.\nInstallez timidity : sudo apt install timidity" \
        -type ok -icon warning
}

# ═══════════════════════════════════════════════════════════════════════════════
# DIALOGUE DE SAUVEGARDE AVEC "NOUVEAU DOSSIER"
# ═══════════════════════════════════════════════════════════════════════════════

namespace eval fdlg {
    variable cur_dir [pwd]   ;# dernier répertoire utilisé
    variable fname   ""
    variable ext     ".abc"
    variable result  ""
    variable ents    {}      ;# {type name} pour chaque ligne du listbox
}

# Ouvre un dialogue de sauvegarde modal.
# Retourne le chemin complet choisi, ou "" si annulé.
proc fdlg::save {title default_name file_ext} {
    variable cur_dir
    variable fname
    variable ext
    variable result

    set fname  $default_name
    set ext    $file_ext
    set result ""

    set d [toplevel .fdlg]
    wm title     $d $title
    wm transient $d .
    wm resizable $d 1 1
    wm protocol  $d WM_DELETE_WINDOW [list fdlg::_cancel $d]
    grab $d

    # ── Barre de navigation ───────────────────────────────────────────────────
    ttk::frame  $d.nav
    ttk::label  $d.nav.lbl -text "Dans :" -anchor e
    ttk::entry  $d.nav.dir -textvariable fdlg::cur_dir -width 48
    ttk::button $d.nav.up  -text "↑ Parent" -width 9 \
        -command fdlg::_go_up
    ttk::button $d.nav.new -text "+ Dossier" -width 10 \
        -command [list fdlg::_new_folder $d]
    grid $d.nav.lbl -row 0 -column 0 -sticky e  -padx {0 4}
    grid $d.nav.dir -row 0 -column 1 -sticky ew -padx 2
    grid $d.nav.up  -row 0 -column 2 -sticky w  -padx 2
    grid $d.nav.new -row 0 -column 3 -sticky w  -padx 2
    grid columnconfigure $d.nav 1 -weight 1
    bind $d.nav.dir <Return> fdlg::_populate

    # ── Listbox fichiers/dossiers ─────────────────────────────────────────────
    ttk::frame $d.lst
    listbox $d.lst.lb -width 60 -height 18 -selectmode single \
        -font {Monospace 10} \
        -yscrollcommand [list $d.lst.sby set] \
        -xscrollcommand [list $d.lst.sbx set]
    ttk::scrollbar $d.lst.sby -orient vertical   -command [list $d.lst.lb yview]
    ttk::scrollbar $d.lst.sbx -orient horizontal -command [list $d.lst.lb xview]
    grid $d.lst.lb  -row 0 -column 0 -sticky nsew
    grid $d.lst.sby -row 0 -column 1 -sticky ns
    grid $d.lst.sbx -row 1 -column 0 -sticky ew
    grid rowconfigure    $d.lst 0 -weight 1
    grid columnconfigure $d.lst 0 -weight 1
    bind $d.lst.lb <Double-Button-1> fdlg::_activate
    bind $d.lst.lb <Button-1>        fdlg::_select

    # ── Nom de fichier ────────────────────────────────────────────────────────
    ttk::frame $d.fn
    ttk::label $d.fn.lbl -text "Nom :" -anchor e -width 6
    ttk::entry $d.fn.e   -textvariable fdlg::fname -width 48
    pack $d.fn.lbl -side left
    pack $d.fn.e   -side left -fill x -expand 1 -padx 4

    # ── Boutons ───────────────────────────────────────────────────────────────
    ttk::frame  $d.btn
    ttk::button $d.btn.ok  -text "Enregistrer" -width 13 \
        -command [list fdlg::_ok $d]
    ttk::button $d.btn.can -text "Annuler"     -width 10 \
        -command [list fdlg::_cancel $d]
    pack $d.btn.can $d.btn.ok -side right -padx 6 -pady 4

    # ── Mise en page ─────────────────────────────────────────────────────────
    pack $d.nav -fill x    -padx 8 -pady {8 2}
    pack $d.lst -fill both -expand 1 -padx 8 -pady 2
    pack $d.fn  -fill x    -padx 8 -pady 2
    pack $d.btn -fill x    -padx 8 -pady {2 8}

    bind $d.fn.e <Return> [list fdlg::_ok $d]

    fdlg::_populate
    focus $d.fn.e
    tkwait window $d
    return $fdlg::result
}

proc fdlg::_populate {} {
    variable cur_dir
    variable ents

    set lb .fdlg.lst.lb
    if {![winfo exists $lb]} return

    # Normaliser et vérifier le répertoire
    set cur_dir [file normalize $cur_dir]
    if {![file isdirectory $cur_dir]} { set cur_dir [file dirname $cur_dir] }

    $lb delete 0 end
    set ents {}

    foreach name [lsort -dictionary \
            [glob -nocomplain -tails -directory $cur_dir -type d *]] {
        $lb insert end "  [string repeat / 1]  $name/"
        lappend ents [list dir $name]
    }
    foreach name [lsort -dictionary \
            [glob -nocomplain -tails -directory $cur_dir *]] {
        if {[file isdirectory [file join $cur_dir $name]]} continue
        $lb insert end "     $name"
        lappend ents [list file $name]
    }
}

proc fdlg::_go_up {} {
    variable cur_dir
    set cur_dir [file dirname $cur_dir]
    fdlg::_populate
}

proc fdlg::_new_folder {parent} {
    variable cur_dir

    # Petit dialogue modal pour saisir le nom
    set ask [toplevel .fdlg_ask]
    wm title     $ask "Nouveau dossier"
    wm transient $ask $parent
    wm resizable $ask 0 0
    grab $ask

    ttk::label $ask.lbl -text "Nom du nouveau dossier :"
    ttk::entry $ask.e   -width 32
    ttk::frame $ask.btn
    ttk::button $ask.btn.ok  -text "Créer"   -width 8 \
        -command [list set ::fdlg_ask_done ok]
    ttk::button $ask.btn.can -text "Annuler" -width 8 \
        -command [list set ::fdlg_ask_done cancel]
    pack $ask.btn.ok $ask.btn.can -side left -padx 6
    pack $ask.lbl $ask.e $ask.btn -fill x -padx 12 -pady 6
    bind $ask.e <Return> [list set ::fdlg_ask_done ok]
    bind $ask <Escape>   [list set ::fdlg_ask_done cancel]
    focus $ask.e

    set ::fdlg_ask_done ""
    tkwait variable ::fdlg_ask_done
    set done $::fdlg_ask_done
    set name [string trim [$ask.e get]]
    destroy $ask
    unset -nocomplain ::fdlg_ask_done

    if {$done ne "ok" || $name eq ""} return
    set path [file join $cur_dir $name]
    if {[catch {file mkdir $path} err]} {
        tk_messageBox -message "Impossible de créer :\n$err" -type ok -icon error
        return
    }
    set cur_dir $path
    fdlg::_populate
}

proc fdlg::_select {} {
    variable ents
    variable fname
    set lb .fdlg.lst.lb
    set sel [$lb curselection]
    if {$sel eq ""} return
    lassign [lindex $ents $sel] type name
    if {$type eq "file"} { set fname $name }
}

proc fdlg::_activate {} {
    variable cur_dir
    variable ents
    set lb .fdlg.lst.lb
    set sel [$lb curselection]
    if {$sel eq ""} return
    lassign [lindex $ents $sel] type name
    if {$type eq "dir"} {
        set cur_dir [file join $cur_dir $name]
        fdlg::_populate
    } else {
        fdlg::_ok .fdlg
    }
}

proc fdlg::_ok {d} {
    variable cur_dir
    variable fname
    variable ext
    variable result
    set f [string trim $fname]
    if {$f eq ""} { focus $d.fn.e; return }
    if {[file extension $f] eq ""} { append f $ext }
    set result [file join $cur_dir $f]
    grab release $d
    destroy $d
}

proc fdlg::_cancel {d} {
    variable result
    set result ""
    grab release $d
    destroy $d
}

# ═══════════════════════════════════════════════════════════════════════════════
# HARMONISATION — VOIX 2
# ═══════════════════════════════════════════════════════════════════════════════
#
# Pour chaque note de la mélodie (V:1), génère une note harmonisante (V:2)
# en cherchant le degré de la gamme le plus proche, puis en descendant d'une
# tierce (ou d'une sixte pour varier). Les silences sont copiés tels quels.

proc harm_chromatic_idx {acc base_upper} {
    global CHROMATIC
    set key [expr {$acc eq "=" ? $base_upper : "${acc}${base_upper}"}]
    set idx [lsearch $CHROMATIC $key]
    if {$idx < 0} { set idx [lsearch $CHROMATIC $base_upper] }
    return [expr {$idx < 0 ? 0 : $idx}]
}

proc harm_nearest_degree {chrom_idx scale} {
    global CHROMATIC
    set best_d 0
    set best_dist 12
    set d 0
    foreach note $scale {
        set sc [lsearch $CHROMATIC $note]
        if {$sc < 0} { set sc 0 }
        set dist [expr {min(abs($sc - $chrom_idx), 12 - abs($sc - $chrom_idx))}]
        if {$dist < $best_dist} { set best_dist $dist; set best_d $d }
        incr d
    }
    return $best_d
}

# Génère la note harmonisante ABC pour une note de mélodie donnée.
proc harm_note {acc letter oct_marks scale slen} {
    set upper [string toupper $letter]
    set mel_oct [expr {$letter eq $upper ? 4 : 5}]
    foreach m [split $oct_marks ""] {
        if {$m eq "'"} { incr mel_oct } elseif {$m eq ","} { incr mel_oct -1 }
    }

    set chrom [harm_chromatic_idx $acc $upper]
    set mel_deg [harm_nearest_degree $chrom $scale]

    # Tierce en dessous (intervalle 2) ; 15 % : sixte (intervalle 5)
    set interval [expr {rand() < 0.15 && $slen >= 6 ? 5 : 2}]
    set harm_deg [expr {$mel_deg - $interval}]
    set harm_oct $mel_oct
    while {$harm_deg < 0} { incr harm_deg $slen; incr harm_oct -1 }
    set harm_oct [expr {max(3, min(5, $harm_oct))}]

    return [note_to_abc [lindex $scale $harm_deg] $harm_oct]
}

# Transforme le contenu d'une mesure : remplace chaque note par la note harmonisante.
proc harmonize_bar {bar_text scale slen} {
    set result ""
    set i 0
    set n [string length $bar_text]

    while {$i < $n} {
        set ch [string index $bar_text $i]

        if {$ch eq " " || $ch eq "\t"} { append result $ch; incr i; continue }

        # Silence : copier tel quel
        if {$ch eq "z"} {
            append result "z"
            incr i
            while {$i < $n && [regexp {[\d/]} [string index $bar_text $i]]} {
                append result [string index $bar_text $i]; incr i
            }
            continue
        }

        # Altération
        set acc ""
        if {$ch eq "^" || $ch eq "_" || $ch eq "="} {
            set acc $ch; incr i; set ch [string index $bar_text $i]
        }

        # Note
        if {[regexp {[A-Ga-g]} $ch]} {
            set letter $ch; incr i
            set oct_marks ""
            while {$i < $n && ([string index $bar_text $i] eq "'" || \
                                [string index $bar_text $i] eq ",")} {
                append oct_marks [string index $bar_text $i]; incr i
            }
            set dur ""
            while {$i < $n && [regexp {[\d/]} [string index $bar_text $i]]} {
                append dur [string index $bar_text $i]; incr i
            }
            append result "[harm_note $acc $letter $oct_marks $scale $slen]${dur}"
        } else {
            # Caractère inconnu (liaison, ornement…) : passer
            append result $ch; incr i
        }
    }
    return $result
}

proc harmonize_abc {} {
    set current [widget_content]
    if {$current eq ""} {
        tk_messageBox -message "Aucun code ABC dans le champ." -type ok -icon warning
        return
    }
    if {[regexp {(^|\n)V:\d} $current]} {
        tk_messageBox \
            -message "Ce code contient déjà des voix (V:n).\nHarmoniser uniquement un morceau mono-voix." \
            -type ok -icon warning
        return
    }

    set scale [key_scale]
    set slen  [llength $scale]

    # Séparer l'en-tête (jusqu'à K: inclus) du corps
    set header {}
    set body   {}
    set past_k 0
    foreach line [split $current \n] {
        if {$past_k} {
            lappend body $line
        } else {
            lappend header $line
            if {[string match "K:*" [string trim $line]]} { set past_k 1 }
        }
    }
    if {!$past_k} { set body $header; set header {} }

    # Construire V:1 et V:2
    set v1 {}
    set v2 {}
    foreach line $body {
        set t [string trim $line]
        if {$t eq "" || $t eq "|"} {
            lappend v1 $t; lappend v2 $t; continue
        }
        # Extraire les mesures (entre les |)
        set bars {}
        foreach part [split $t "|"] {
            set p [string trim $part]
            if {$p ne ""} { lappend bars $p }
        }
        if {[llength $bars] == 0} {
            lappend v1 $t; lappend v2 $t
        } else {
            set h_bars {}
            foreach b $bars { lappend h_bars [harmonize_bar $b $scale $slen] }
            lappend v1 "| [join $bars { | }] |"
            lappend v2 "| [join $h_bars { | }] |"
        }
    }

    set new_abc "[join $header \n]\nV:1\n[join $v1 \n]\nV:2\n[join $v2 \n]\n"
    set ::abc_output $new_abc
    .out.txt delete 1.0 end
    .out.txt insert end $new_abc
}

proc copy_to_clipboard {} {
    clipboard clear
    clipboard append [widget_content]
    tk_messageBox -message "Copié dans le presse-papiers !" -type ok -icon info
}

proc save_file {} {
    global cfg
    set fn [fdlg::save "Enregistrer le fichier ABC" "$cfg(title)" ".abc"]
    if {$fn eq ""} return
    set fh [open $fn w]
    puts $fh [widget_content]
    close $fh
    tk_messageBox -message "Sauvegardé : $fn" -type ok -icon info
}

proc save_settings {} {
    global cfg
    set fn [fdlg::save "Sauvegarder les réglages" "réglages" ".abcami"]
    if {$fn eq ""} return
    set fh [open $fn w]
    puts $fh "# Réglages abcami"
    foreach {k v} [lsort -stride 2 [array get cfg]] {
        puts $fh "set cfg($k) [list $v]"
    }
    close $fh
    tk_messageBox -message "Réglages sauvegardés." -type ok -icon info
}

proc load_settings {} {
    global cfg
    set fn [tk_getOpenFile \
        -filetypes {{"Réglages abcami" ".abcami"} {"Tous" "*"}}]
    if {$fn eq ""} return
    if {[catch {source $fn} err]} {
        tk_messageBox -message "Erreur de chargement :\n$err" -type ok -icon error
        return
    }
    toggle_form_opts
    toggle_arc_opts
    tk_messageBox -message "Réglages chargés." -type ok -icon info
}

# ═══════════════════════════════════════════════════════════════════════════════
# INTERFACE
# ═══════════════════════════════════════════════════════════════════════════════

proc make_label_entry {parent row label var {width 8}} {
    global cfg
    ttk::label $parent.l$row -text $label -anchor e
    ttk::entry $parent.e$row -textvariable cfg($var) -width $width
    grid $parent.l$row -row $row -column 0 -sticky e -padx 4 -pady 2
    grid $parent.e$row -row $row -column 1 -sticky w -padx 4 -pady 2
}

proc make_scale_row {parent row label var from to} {
    global cfg
    ttk::label $parent.l$row -text $label -anchor e
    ttk::scale $parent.s$row -from $from -to $to \
        -variable cfg($var) -orient horizontal -length 130 \
        -command [list snap_int $var]
    ttk::label $parent.v$row -textvariable cfg($var) -width 4 -anchor w
    grid $parent.l$row -row $row -column 0 -sticky e  -padx 4 -pady 2
    grid $parent.s$row -row $row -column 1 -sticky ew -padx 4 -pady 2
    grid $parent.v$row -row $row -column 2 -sticky w  -padx 2 -pady 2
}

proc snap_int {var val} {
    global cfg
    set cfg($var) [expr {int(round($val))}]
}

proc toggle_form_opts {} {
    global cfg
    set state [expr {$cfg(use_form) ? "normal" : "disabled"}]
    foreach w {.top.algo.pat_lbl .top.algo.pat_cb .top.algo.len_lbl .top.algo.len_sp} {
        $w configure -state $state
    }
}

proc toggle_arc_opts {} {
    global cfg
    set state [expr {$cfg(use_arc) ? "readonly" : "disabled"}]
    .top.algo.arc_cb  configure -state $state
    .top.algo.arc_lbl configure -state [expr {$cfg(use_arc) ? "normal" : "disabled"}]
}

# ── Fenêtre principale ────────────────────────────────────────────────────────
wm title . "abcami — Générateur ABC"
wm resizable . 1 0
ttk::style theme use clam

ttk::frame .top
ttk::frame .out
pack .top -side top -fill x    -padx 8 -pady 6
pack .out -side top -fill both -expand 1 -padx 8 -pady 4

# ── Panneau : Informations ────────────────────────────────────────────────────
ttk::labelframe .top.info -text "Informations" -padding 6
make_label_entry .top.info 0 "Titre :"       title    18
make_label_entry .top.info 1 "Compositeur :" composer 18

# ── Panneau : Rythme & Structure ─────────────────────────────────────────────
ttk::labelframe .top.rythm -text "Rythme & Structure" -padding 6
make_label_entry .top.rythm 0 "Tempo (BPM) :" tempo 6

ttk::label    .top.rythm.lkey -text "Tonalité :" -anchor e
ttk::combobox .top.rythm.ckey -textvariable cfg(key) -values $ALL_KEYS \
    -width 10 -state readonly
grid .top.rythm.lkey -row 1 -column 0 -sticky e -padx 4 -pady 2
grid .top.rythm.ckey -row 1 -column 1 -sticky w -padx 4 -pady 2

ttk::label    .top.rythm.lscale -text "Gamme :" -anchor e
ttk::combobox .top.rythm.cscale -textvariable cfg(scale_type) -values $SCALE_TYPES \
    -width 13 -state readonly
grid .top.rythm.lscale -row 2 -column 0 -sticky e -padx 4 -pady 2
grid .top.rythm.cscale -row 2 -column 1 -sticky w -padx 4 -pady 2

ttk::label .top.rythm.lm -text "Chiffrage :" -anchor e
ttk::frame .top.rythm.fm
ttk::combobox .top.rythm.fm.num -textvariable cfg(meter_num) \
    -values {2 3 4 6 9 12} -width 3 -state readonly
ttk::label    .top.rythm.fm.sep -text "/"
ttk::combobox .top.rythm.fm.den -textvariable cfg(meter_den) \
    -values {2 4 8 16}     -width 3 -state readonly
pack .top.rythm.fm.num .top.rythm.fm.sep .top.rythm.fm.den -side left
grid .top.rythm.lm -row 3 -column 0 -sticky e -padx 4 -pady 2
grid .top.rythm.fm -row 3 -column 1 -sticky w -padx 4 -pady 2

make_label_entry .top.rythm 4 "Nb mesures :" measures 6

ttk::label   .top.rythm.lr -text "Silences (%) :" -anchor e
ttk::spinbox .top.rythm.sr -textvariable cfg(rest_pct) \
    -from 0 -to 100 -increment 5 -width 5
grid .top.rythm.lr -row 5 -column 0 -sticky e -padx 4 -pady 2
grid .top.rythm.sr -row 5 -column 1 -sticky w -padx 4 -pady 2

# ── Panneau : Répartition des durées ─────────────────────────────────────────
ttk::labelframe .top.weights -text "Répartition des durées (%)" -padding 6
foreach {row lbl var} {
    0 "Rondes :"      w_ronde
    1 "Blanches :"    w_blanche
    2 "Noires :"      w_noire
    3 "Croches :"     w_croche
    4 "Doubles-cr. :" w_double
} { make_scale_row .top.weights $row $lbl $var 0 100 }

# ── Panneau : Tessiture & Mouvement ──────────────────────────────────────────
ttk::labelframe .top.pitch -text "Tessiture & Mouvement" -padding 6

ttk::label   .top.pitch.lo_l -text "Octave basse :" -anchor e
ttk::spinbox .top.pitch.o_lo -textvariable cfg(octave_low) -from 2 -to 7 -width 4
grid .top.pitch.lo_l -row 0 -column 0 -sticky e -padx 4 -pady 2
grid .top.pitch.o_lo -row 0 -column 1 -sticky w -padx 4 -pady 2

ttk::label   .top.pitch.hi_l -text "Octave haute :" -anchor e
ttk::spinbox .top.pitch.o_hi -textvariable cfg(octave_hi) -from 2 -to 7 -width 4
grid .top.pitch.hi_l -row 1 -column 0 -sticky e -padx 4 -pady 2
grid .top.pitch.o_hi -row 1 -column 1 -sticky w -padx 4 -pady 2

make_scale_row .top.pitch 2 "Spread :" spread 1 7

# ── Ligne 0 : 4 panneaux côte à côte ─────────────────────────────────────────
grid .top.info    -row 0 -column 0 -sticky nsew -padx 4 -pady 2
grid .top.rythm   -row 0 -column 1 -sticky nsew -padx 4 -pady 2
grid .top.weights -row 0 -column 2 -sticky nsew -padx 4 -pady 2
grid .top.pitch   -row 0 -column 3 -sticky nsew -padx 4 -pady 2

# ── Ligne 1 : Panneau Algorithme ─────────────────────────────────────────────
ttk::labelframe .top.algo -text "Algorithme" -padding 6
grid .top.algo -row 1 -column 0 -columnspan 4 -sticky ew -padx 4 -pady 2

# Gauche : 4 options indépendantes
ttk::checkbutton .top.algo.cb_markov \
    -text "Chaîne de Markov  (conduite des voix)" \
    -variable cfg(use_markov)
ttk::checkbutton .top.algo.cb_hrhythm \
    -text "Rythme hiérarchique  (temps forts = notes longues)" \
    -variable cfg(use_hrhythm)

# Arc dans un sous-cadre (checkbox + label + combobox)
ttk::checkbutton .top.algo.cb_arc \
    -text "Arc mélodique" -variable cfg(use_arc) -command toggle_arc_opts
ttk::label    .top.algo.arc_lbl -text "Contour :" -anchor e
ttk::combobox .top.algo.arc_cb  -textvariable cfg(arc_shape) \
    -values {"Arche" "Montée" "Descente" "Vague"} -width 9 -state readonly
ttk::frame .top.algo.farc
pack .top.algo.cb_arc  -in .top.algo.farc -side left
pack .top.algo.arc_lbl -in .top.algo.farc -side left -padx {8 2}
pack .top.algo.arc_cb  -in .top.algo.farc -side left

ttk::checkbutton .top.algo.cb_mrepeat \
    -text "Répétition du motif mélodique  (rejoue la 1ʳᵉ mesure de A)" \
    -variable cfg(use_motif_repeat)

grid .top.algo.cb_markov  -row 0 -column 0 -sticky w -padx 6 -pady 2
grid .top.algo.cb_hrhythm -row 1 -column 0 -sticky w -padx 6 -pady 2
grid .top.algo.farc       -row 2 -column 0 -columnspan 2 -sticky w -padx 6 -pady 2
grid .top.algo.cb_mrepeat -row 3 -column 0 -columnspan 2 -sticky w -padx 6 -pady 2

# Séparateur vertical
ttk::separator .top.algo.sep -orient vertical
grid .top.algo.sep -row 0 -column 2 -rowspan 4 -sticky ns -padx 10

# Droite : Forme, Cadences, Motifs, Variations
ttk::checkbutton .top.algo.cb_form \
    -text "Forme globale" \
    -variable cfg(use_form) -command toggle_form_opts
ttk::label    .top.algo.pat_lbl  -text "Modèle :" -anchor e
ttk::combobox .top.algo.pat_cb   -textvariable cfg(form_pattern) \
    -values {"AABA" "ABAB" "ABAC" "ABBA" "AAB" "AB" "AABB"} \
    -width 6 -state readonly
ttk::label    .top.algo.len_lbl  -text "Phrase :" -anchor e
ttk::spinbox  .top.algo.len_sp   -textvariable cfg(phrase_len) \
    -from 1 -to 16 -increment 1 -width 4
ttk::label    .top.algo.len_unit -text "mesures" -anchor w

ttk::checkbutton .top.algo.cb_cad \
    -text "Cadences V→I en fin de phrase" -variable cfg(use_cadence)
ttk::checkbutton .top.algo.cb_motif \
    -text "Motifs rythmiques  (patrons pré-définis par mesure)" \
    -variable cfg(use_motifs)
ttk::checkbutton .top.algo.cb_var \
    -text "Variations sur les reprises  (notes et rythme légèrement altérés)" \
    -variable cfg(use_variation)

grid .top.algo.cb_form   -row 0 -column 3 -sticky w -padx 6 -pady 2
grid .top.algo.pat_lbl   -row 0 -column 4 -sticky e -padx 2
grid .top.algo.pat_cb    -row 0 -column 5 -sticky w -padx 2
grid .top.algo.len_lbl   -row 0 -column 6 -sticky e -padx 6
grid .top.algo.len_sp    -row 0 -column 7 -sticky w -padx 2
grid .top.algo.len_unit  -row 0 -column 8 -sticky w -padx 2
grid .top.algo.cb_cad    -row 1 -column 3 -columnspan 6 -sticky w -padx 6 -pady 2
grid .top.algo.cb_motif  -row 2 -column 3 -columnspan 6 -sticky w -padx 6 -pady 2
grid .top.algo.cb_var    -row 3 -column 3 -columnspan 6 -sticky w -padx 6 -pady 2

# ── Ligne 2 : boutons ─────────────────────────────────────────────────────────
ttk::frame .top.btns
grid .top.btns -row 2 -column 0 -columnspan 4 -pady 6

ttk::button .top.btns.gen   -text "Générer"             -command generate_abc      -width 12
ttk::button .top.btns.harm  -text "Harmoniser"          -command harmonize_abc     -width 12
ttk::button .top.btns.play  -text "Jouer"               -command play_abc          -width 8
ttk::button .top.btns.copy  -text "Copier"              -command copy_to_clipboard -width 10
ttk::button .top.btns.save  -text "Enregistrer…"        -command save_file         -width 12
ttk::button .top.btns.lset  -text "Charger réglages…"   -command load_settings     -width 16
ttk::button .top.btns.sset  -text "Sauver réglages…"    -command save_settings     -width 16
ttk::button .top.btns.quit  -text "Quitter"             -command exit              -width 9

pack .top.btns.gen .top.btns.harm .top.btns.play .top.btns.copy .top.btns.save \
     .top.btns.lset .top.btns.sset .top.btns.quit \
     -side left -padx 4

# ── Zone de sortie ABC ────────────────────────────────────────────────────────
ttk::label .out.lbl -text "Code ABC  (généré ou collé) :" -anchor w
text .out.txt -width 76 -height 20 -font {Monospace 10} \
    -yscrollcommand {.out.sb set} -wrap word
ttk::scrollbar .out.sb -command {.out.txt yview}

pack .out.lbl -side top  -anchor w
pack .out.sb  -side right -fill y
pack .out.txt -side left  -fill both -expand 1

# ── Init ──────────────────────────────────────────────────────────────────────
toggle_form_opts
toggle_arc_opts
generate_abc
