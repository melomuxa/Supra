# Motion spec v0 (M1) — სუფრა

Owner: animator. Data: `client/data/motion.json` (all numbers here are mirrored there; the JSON wins). Everything is `PLACEHOLDER` until tuned on a device. Animation is driven only by the logic event list (`match-rules.md` §14); the view never changes game state.

## 1. Motion language

Five durations, three curves, reused everywhere.

| Token | Value | Use |
|---|---|---|
| `t_fast` | 140 ms | swap |
| `t_clear` | 150 ms | pop / clear |
| `t_fall` | 55 ms per cell, min 110 ms | gravity, spawn |
| `t_settle` | 90 ms | landing bounce |
| `t_ui` | 350 ms | popups, banners, result delay |

| Curve | Ease string | Feel |
|---|---|---|
| Snap | `quad_out` | things the player caused (swap) |
| Gravity | `quad_in` | fall and spawn; accelerates, then lands |
| Pop | `back_in` | clear: tiny anticipation swell, then shrinks to 0 |
| Soft | `sine_in_out` / `cubic_in_out` | reject wobble, shuffle, hint pulse |

Rules: no motion over 400 ms in the board loop except the shuffle (380) and the score popup (520, non-blocking); the board never waits for a non-blocking effect.

## 2. Per-event table (M1)

Pieces cleared in one wave share one pop time. "Blocking" = input stays locked until `input_ready`.

| Event | What moves | Keys | Plays together |
|---|---|---|---|
| `swap_rejected` | Dragged tile nudges 10 px toward target and returns; reason `no_match`: also a short sideways wobble. Other reasons (`hole`, `immovable`, `not_adjacent`): nudge only. | `swap_reject` 220 ms `sine_in_out` | Reject SFX cue; no state change; not blocking beyond its own 220 ms |
| `swapped` | Both tiles exchange cells, 6 % squash on the dragged one at the midpoint | `swap` 140 ms `quad_out` | `moves_changed`: HUD counter ticks down at swap start |
| `moves_changed` | Counter digit slides 1 step (instant under reduce motion) | `score_popup`-class, 150 ms | with `swapped` |
| `cascade_step` (step ≥ 2) | Nothing moves; waits, then raises escalation level (§3) | `cascade_step_pause_ms` 50 | Multiplier badge pops in at the board edge |
| `matched` | Matched cells get a 1-frame highlight (white tint) | within `clear` | immediately before wave 0 |
| `tiles_cleared` (wave 0) | Each tile swells to 1.12 then shrinks to 0 (`back_in`), staggered in row-major order by `stagger_ms` 12, total stagger capped at 60 ms; small dust puff per tile | `clear` 150 ms | `blocker_damaged/cleared` for cells in the wave: floor tile cracks/fades in the same 150 ms |
| `tiles_cleared` (wave n ≥ 1) | Same pop; wave n starts `wave_gap` = 70 ms after wave n−1 starts, so ripples read outward | `clear`; M2 | with its `special_activated` effect |
| `score_changed` | Floating "+N" rises 36 px from the group centroid and fades; HUD score counts up | `score_popup` 520 ms, non-blocking | with the clear of that step |
| `goal_progress` | Goal icon in the HUD bumps (scale 1.15, 120 ms); a `completed` goal gets a tick | 120 ms `back_out` | non-blocking, runs during the fall |
| `tiles_fell` | Each moved piece falls from→to; duration = `ms_per_cell` × cells, min 110 ms; on landing a 5 px down-then-up settle (`bounce_px`, `bounce_ms`) | `fall` | all columns start together; the settle of a tile may overlap the next step's pause |
| `tiles_spawned` | New tiles enter from `from` (clipped to the mask at the segment top), fall like `tiles_fell`, same start time | `spawn` ease `quad_in`, duration by distance as `fall` | together with `tiles_fell` of the same step |
| `no_moves` | Banner "no moves" (text from i18n) slides in over the board, holds | `extra.no_moves_banner_ms` 600 | blocks; precedes `shuffled` |
| `shuffled` | `permute`: every moved piece glides on a straight path from→to with a per-piece delay of 0 to 60 ms by distance. `reroll`: changed tiles pop out and in (`clear` then reverse) | `shuffle` 380 ms `cubic_in_out` | Wind-gust sound cue; board dims 10 % during the move |
| `level_won` / `level_lost` | Board holds 1 beat, then result popup rises | `result_popup_delay_ms` 350 | after the last `tiles_fell`/`tiles_spawned` has settled |
| `input_ready` | Unlocks input; restarts the hint idle timer (5000 ms per R-145) | none | |
| `level_started` | Tiles drop in by column (left to right, 25 ms apart) with `fall` | `fall` | HUD slides in 350 ms |
| Hint (R-145) | The two tiles of the hinted swap pulse scale 1.0 to 1.08 and back, looping until input or board change | `hint` pulse 700 ms `sine_in_out`; looping, so off under reduce motion | |

Not in M1 (see §7, M2 spec): `combo_activated`, `special_activated`, `special_created`, `booster_used`.

## 3. Cascade escalation (bigger, not slower)

Step times never grow: every step uses the same 150 / 55 / 50 ms values. Escalation is carried by intensity only, driven by `cascade_step.step` (level L = min(step − 1, 5)):

- Pop swell and puff size: +3 % per level, cap +15 %.
- Particles per tile: 4, plus 1 per level (global cap in §5).
- Pop SFX pitch: one semitone step up per level, cap 5 (cue request to `audio-designer`).
- Score popup font scale: +6 % per level, and the multiplier badge (100/150/200/250/300 %) shows from step 2.
- At level 3 and above: a short board flash (white overlay, alpha 0.12, 80 ms) and a 4 px shake (`extra.shake_*`). Both are removed under reduce motion.
- Cascades beyond step 6 repeat level 5; nothing gets slower or longer.

## 4. Reduce motion (A-20/A-21)

`reduce_motion{time_scale 0.5, bounce false, shake false}`. Interpretation: `time_scale` is a divisor of time, i.e. durations are multiplied by 0.5 (faster, per A-21 "0.5× duration"). When on:

- Swap, reject (nudge only, no wobble), clear, fall and shuffle all run at 0.5× duration; fall has no settle bounce.
- No shake, no flash, no hint pulse (hint becomes a static highlight ring on the two tiles), no looping animation, no particle bursts (one static highlight per cleared wave instead), no escalation scale. Counters change instantly; score popups fade in place without rising; popups crossfade in 100 ms.
- Shuffle: tiles cross-fade to their new cells in 190 ms instead of gliding.
- Information is preserved: the player can still see what moved and where.

## 5. Performance budget

- At most 120 live particles on screen (`extra.particles_max_on_screen`); pooled and preallocated at level load, no per-frame allocation. Over budget: drop the oldest decorative puffs first, never tile animations.
- Tweens: reuse a tween object pool; at most 1 tween per piece; a whole-board step may run up to 64 concurrent tweens.
- Particles use a single shared texture atlas, additive or normal blend only, no custom shaders in M1. Flash is one reused ColorRect.
- Shake: max 6 px, 160 ms, only on big events (cascade level 3 and above, M2 specials); never stacked.
- Target 60 fps on a mid-range phone; if frame time exceeds 20 ms for 10 frames, the view halves particle counts for the rest of the level.

## 6. Typical turn budget

Swap 140 + step 1 (clear 150 + stagger about 35 + fall of 3 cells 165 + settle 90 = about 440) + pause 50 + step 2 (about 440) = **about 1.07 s** to `input_ready`. A no-cascade turn is about 0.58 s. A 4-step chain is about 1.9 s only because each extra step is real board change; fall durations are the only thing that scale.

## 7. M2 motion spec (PLACEHOLDER, tune on device)

Status: v1 for M2. Existing `motion.json` keys keep their values (the JSON wins on conflict); new keys are in §7.12. The M1 preview numbers that differ (Falcon 350 ms) are now the *range*; the default stays the JSON's 240 ms.

### 7.0 Rules for every M2 effect

- **Legibility at 41-42 pt tiles:** one idea per effect; an effect is a shape change plus at most one particle family. Colour changes are never the only signal (shape, scale or motion also change). Effects carry **no text**; the only words are existing i18n labels (`special.label_ms`).
- **Cultural rules (cultural-lead §E):** no wine or drinking imagery, no liquid of any kind (no splash, drip, stain, fill level), no raised horn or toasting; the Qvevri is always an **empty clay jar** (dry clay dust and shards); no cross-shaped vine (tendrils curl and branch as a spiral or fan, never a plus or X); no crosses in line/cross combo shapes either (the "cross" of line+line is two streaks, drawn as streaks).
- **Order with cascades:** an effect belongs to the `step` of its event. A step plays: `matched` flash, wave 0 pop, then per wave `special_activated` effect + its pop (waves start `wave_gap` 70 ms apart), then blocker events, `special_created` pop-in, fall and spawn. Effects never delay the next step beyond their own blocking time listed below. Non-blocking = runs while the board continues.
- **Escalation (§3) still applies** to pop size and particles of every cleared tile; special effects have fixed intensity (they are the big moments) so a cascade cannot make them heavier.
- **Shake rule (all M2):** at most one shake per *turn-phase*; a second trigger inside 400 ms is dropped, not stacked. Max 6 px, 160 ms (`extra.shake_*`). Reduce motion: all shakes off.
- **Low-end Android budget:** total live particles <= 120 (§5). Per-effect budgets below are *peak simultaneous*; when two effects overlap, each is scaled so the sum stays <= 120, oldest decorative first. One reused full-board flash rect, one reused ring sprite, one reused streak sprite (pooled, preallocated at level load). Tweens: at most 1 per piece, plus pooled effect tweens, whole board <= 64.
- **Reduce motion (RM) common form:** durations x0.5, no shake, no flash, no zoom/scale swell above 1.0, no particles (one static highlight per affected cell, 120 ms fade), no looping. Information kept: affected cells are outlined in the activating special's colour for the effect time.

### 7.1 Special creation (`special_created`, source `match` or `combo`)

Player must understand: "my match made a special piece, here". Blocking: no (rides on the fall). Created after the chain, so it appears where the group spawned (`spawn` cell) while the cleared tiles around fall.

| Kind | Motion | ms | Ease | Particles / shake | RM | Cue |
|---|---|---|---|---|---|---|
| All four | Tiles of the group glide 60 % of the way to the spawn cell while shrinking, a base tile swaps to the special sprite, pops 1.0 to `created_pop_scale` (1.3) to 1.0; the HUD label of the kind rises `label_rise_px` and fades over `label_ms` | `created_ms` 200 (match), `convert_ms` 160 (combo conversion, tile keeps its id); label 900 non-blocking | `quad_out` pop, `back_out` settle | 6 sparkle motes (all kinds), no shake | Pop only to 1.0 (no swell), crossfade plain to special in 100 ms, label fades in place | `sfx_special_create` + `sfx_special_create_arrow`, `_falcon`, `_qvevri`, `_tamada` (variants) |
| Arrow (ისარი) | Two small arrowhead glints slide out along its axis (row or column) and return, once, 120 ms | +120 | `sine_in_out` | 2 motes | static axis glints, no slide | as above |
| Falcon (მიმინო) | Wings flick open once (scale X 0.8 to 1.0), 100 ms | +100 | `back_out` | 4 feather motes | no flick | |
| Qvevri Bomb | Dry clay-dust puff from the base, 120 ms; no liquid | +120 | `quad_out` | 6 dust motes (terracotta) | none | |
| Tamada | Warm gold ring expands to 1.6 tiles and fades, 200 ms | +200 | `cubic_out` | 1 ring + 4 motes | ring static at 1.2, 120 ms fade | |

Combo conversion (R-094/095/099c): converted tiles flip one by one in row-major order, 20 ms apart, capped at 200 ms total (the cap makes 20+ conversions still read as a wave).

### 7.2 Special activation (`special_activated`, then its `tiles_cleared` wave)

`targets` is the area. The special's own cell pops first, the effect travels, targets pop on arrival. Each activation is blocking for its own time (the next wave waits). Wave pop = `clear` 150 ms.

| Special | Motion | ms (default / range) | Ease | Budget / shake | RM | Cue |
|---|---|---|---|---|---|---|
| Arrow ISARI line_h / line_v | A bright streak sprite from the piece to both board edges along the line; targets pop as the streak passes, 25 ms per cell (cap 200 ms) | `activate_ms` 160 + travel 25/cell, 110-200 | `linear` streak, `back_in` pops | 1 streak sprite per direction, 8 trail motes max; shake 3 px | cells outlined, all pop together at 0.5x | `sfx_arrow_fire` |
| Falcon | Falcon lifts (scale 1.15, 60 ms), flies on a bezier arc to the target (arc height 1.5 tiles), 5 feather motes trail; lands, target pops, small puff. Empty `targets` (`[]`): falcon circles once and dissolves, no flight | `falcon_flight_ms` 240 (range 240-350, scaled by distance 0.6 ms per px, clamped) | `cubic_in_out` flight | 10 motes; shake none | flight replaced by a 120 ms line draw from falcon to target; falcon fades; target pops | `sfx_falcon_launch`, `sfx_falcon_hit` |
| Qvevri Bomb (3x3) | Clay piece cracks (60 ms: crack decal, scale 1.1), ring of terracotta dust and shard sprites expands over the 3x3 in 220 ms; targets pop at ring contact. Dry shards only, no splash, no stain | 60 + 220 = 280 (range 240-320); `flash_ms` 280 overlay on the 3x3 | `quad_out` ring | 14 dust + 8 shards = 22; shake 5 px | 3x3 outlined 160 ms, no ring | `sfx_qvevri_burst` |
| Tamada burst (colour burst) | Gold ring from the piece (200 ms). Target kind tiles get a 100 ms gold outline, then pop in a ripple ordered by distance, 12 ms per step, cap 150 ms. Shows who is hit before they vanish | 200 ring + <= 150 ripple, 300-400 | `cubic_out` ring | ring + up to 16 motes (1 per target, cap 16); shake 4 px | outline only then simultaneous pop | `sfx_tamada_burst` |

Chain activation (special hit by another special): the hit special does a 80 ms wiggle (+-6 degree rotation, RM: none) before its own effect so the player reads "chain". `special.activate_ms` stays the base.

### 7.3 Combo classes (`combo_activated`)

Eleven combos, four animations, all driven by the same keys. Blocking; total time <= 700 ms before the cleared-wave pops. Two swapped pieces first slide together (the `swapped`-style glide, 140 ms), merge into one flash at `center`, then the class effect plays.

| Class | Combos | Effect | Total ms | Budget / shake | RM | Cue |
|---|---|---|---|---|---|---|
| A. Area stack | line+line, line+bomb, bomb+bomb, burst+burst | Merged piece pulses 1.0 to 1.4 (`combo.ms` 260), then the area effect of 7.2 scaled up: line+line = two streaks (row and column, no cross glyph), line+bomb = three-wide streaks (3 rows and 3 columns, 1.0-tile thick glow), bomb+bomb = 5x5 dust ring, burst+burst = board-wide gold wave from centre, ripple by distance, 14 ms per ring, cap 300 ms | 260 + 280-450 = 540-710 | up to 40 particles; shake 6 px (the max); board flash alpha 0.12 only for burst+burst | outlines only, pops simultaneous at 0.5x | `sfx_combo_area` (+ `sfx_combo_burst_burst`) |
| B. Burst + tile | burst+tile | Tamada ring, tiles of that kind outlined and popped by ripple (as Tamada burst, 7.2); both swapped pieces consumed | 260 + 350 = 610 | 16 motes; shake 4 px | as Tamada RM | `sfx_tamada_burst` |
| C. Convert and fire | burst+line, burst+bomb, burst+falcon | Gold ring, then every plain unlocked tile of the kind flips to the new special type (20 ms apart, cap 200 ms, `special_created` source `combo`), then they activate as queued waves (row-major, `wave_gap` 70 ms, **cap on total wave time 500 ms**: waves beyond the cap play 2x faster so a 12-conversion combo stays under ~1.2 s) | 260 + 200 + <= 500 = <= 960 | converted tiles use the creation motes only (2 each, cap 24); each activation reuses 7.2 at 0.7x particle count; one shake total 6 px at the first activation | flips crossfade, activations as RM above | `sfx_combo_convert`, then each special's own activation cue (rate-limited to 4 per 100 ms by the audio designer) |
| D. Falcon pair | falcon+falcon, falcon+line, falcon+bomb | Merged falcon splits into the needed number of falcons (3 for falcon+falcon), each flies in turn, 80 ms apart, to its R-0F1 target; falcon+line / +bomb: one falcon flies to T, then the line or 3x3 effect plays at T | 260 + flight 240-350 + (80 x 2 stagger or 160-280 area) = 500-900 | <= 30 particles; shake 5 px at the final landing only | line draws as 7.2 RM, then pops | `sfx_falcon_launch`, `sfx_combo_falcon` |

The combo name label (e.g. a Georgian combo label) is not designed here: if cultural-lead wants one it reuses the `special.label_ms` rising label; no new key.

### 7.4 Boosters (`booster_used`)

Both cost no move; neither can fail mid-animation (a rejection is `booster_rejected`, see 7.12).

| Booster | Trigger | Player must understand | Motion | ms | Budget / shake | RM | Cue |
|---|---|---|---|---|---|---|---|
| Chokha Whip (ჩოხა) | `booster_used whip`, then waves of the normal step | "this one cell was hit" | The HUD slot icon flicks toward the target (a 120 ms line from slot to cell), a bright arc streak crosses the cell (a swoosh, curved, never a cross), cell pops; a crate hit shows 7.5; a lock or vine hit shows 7.6. No dress or cloth fills the screen | `whip_ms` 180 (range 160-240) + normal clear | 6 motes; shake 3 px (crate only: 4 px) | 100 ms outline on the cell, plain pop | `sfx_whip_crack` |
| Mountain Wind (მთის ქარი) | `booster_used wind`, then `shuffled` | "everything was re-arranged, not lost" | Wind lines (4 soft horizontal streaks, 20 % alpha) sweep left to right across the board in 300 ms, the shuffle `permute` glide (380 ms) runs under it, board dim 10 % for the move. Ingredients, crates and vined tiles stay put (shown by being unaffected by the sweep: dust drifts around them) | 300 sweep + 380 shuffle, overlapping (total 420-500) | 4 streaks + 12 motes; no shake | no streaks; the existing RM cross-fade shuffle (190 ms) | `sfx_wind_gust` (shared with auto shuffle, different strength) |

Target-picking mode (before `booster_used`): the board dims 10 % over 150 ms and untargetable tiles show the UX crossed-out outline; this is UX-owned, the animator only supplies the 150 ms dim (key `booster.dim_ms`).

### 7.5 Qvevri crate (`blocker_damaged` crate, `blocker_cleared` crate)

Player must understand: "the jar took a hit; one more breaks it" (hp 2 to 1 shows a crack).

- **Hit, hp_after 1:** jar squashes to `hit_scale` 0.88 and springs back (`hit_ms` 120); a crack decal fades in (60 ms, stays); 4 clay dust motes puff from the crack. No sound of liquid; no tint. A second hit to a Whip-hit (hp 3 deal) skips straight to break.
- **Hit, higher hp (levels using hp 3):** same, different crack decal per hp (hp 2 = hairline, hp 1 = wide).
- **Break:** jar splits into 3 clay shard sprites that fly 0.6 tile outward and fall 40 px while fading, plus dust; the interior is empty (never filled, never wet); cell empties, normal refill follows. `clear_ms` 180 shared with the board; shards 260 ms, non-blocking.
- Budget: hit 4 motes; break 10 (3 shards + 7 dust); shake 2 px on break only.
- Several hits in one step are one hit event (rule R-058), so no extra stacking.
- **RM:** squash and shards removed; crack decal crossfades in 100 ms; on break the jar fades out in 100 ms.
- **Cues:** `sfx_qvevri_hit`, `sfx_qvevri_break` (clay, dry).

### 7.6 Lock and floor

- **Lock removed** (`blocker_cleared lock`): lock overlay (padlock-free; a simple clasp or latch, painter's choice) pops open (scale 1.0 to 1.2 then 0 in `clear_ms` 180) with 3 metal motes; the tile underneath stays and does a `hit_scale` nudge. `sfx_lock_open`.
- **Floor hit/clear** (`blocker_damaged/cleared floor`): the floor tile under a cleared cell cracks (60 ms decal, per hp state) and fades at hp 0 over `clear_ms`; 2 dust motes. Shares the tile's pop time, never delays input. `sfx_floor_crack`.
- **RM:** overlay and decals crossfade 100 ms, no motes.

### 7.7 Grapevine (Kakheti)

Shape rule: leaves and curled tendrils, never an X or plus, no grapes with juice, no wine drops. Vine count never shown as text by the animator; the UX HUD does that.

| Event | What the player must understand | Motion | ms | Budget | RM | Cue |
|---|---|---|---|---|---|---|
| `vine_telegraph` (cell) | "this tile will be covered next turn" | A small green sprout (curl) appears at the cell edge and pulses scale 1.0 to 1.1 with alpha oscillating 1.0 to `telegraph_alpha_min` (0.25 to 1.0); loops until the spread resolves (`vine_spread` or removal). Moves to the new cell instantly if re-telegraphed. `cell: null` (void): no effect, a 150 ms ping on the vine count HUD | pulse `telegraph_pulse_ms` 700, looping; fade-in 150 | 1 sprite, no particles; looping on one cell only | static sprout at alpha 0.8 with an outline ring (no loop) | `sfx_vine_sprout` (quiet) |
| `vine_spread` (cell, id) | "the vine took this tile" | The sprout grows 0.4 to 1.0 and the tendrils curl over the tile in `vine_grow_ms` 300 (the tile itself does not move); 3 leaf motes; non-blocking, runs while `input_ready` unlocks if no other blocker is pending (spread is turn-end, so the board waits at most 300 ms, never longer) | 300 | 3 motes; no shake | 100 ms crossfade, no grow | `sfx_vine_grow` |
| `blocker_cleared vine` (cut) | "I cut it, the tile is free" | The overlay snips: tendrils split in two halves that rotate 15 degrees apart and fade while 4 leaf motes flutter away (drift down-right 20 px, rotating) in `vine_cut_ms` 180 (flutter motes live 400 ms, non-blocking); the tile under it pops `hit_scale`. A cut that postpones the sprout: the sprout pulse restarts at full alpha for one beat (no new sprite) | 180 | 4 motes | overlay fades 100 ms, no motes | `sfx_vine_cut` |
| Vine bound to a falling tile | none: the overlay moves with the tile | | | | | |

### 7.8 Ingredient drop and River Cobblestone (`ingredient_dropped`)

Same primitive: a non-matchable piece falls, exits at the bottom row. The piece art tells the difference (river stone vs dish item); the motion is shared but cobblestones are heavier.

- **While falling:** normal fall; the landing settle bounce is `ingredient_bounce_px` 8 (tile: 5), `bounce_ms` 90. Cobblestone: 8 px; dish-item ingredients: 6 px (new key `obstacle.ingredient_item_bounce_px`).
- **Exit** (`ingredient_dropped`, cell on the bottom row, between two `tiles_fell` passes): the piece does one extra 6 px downward press (60 ms), then slides down off the board while shrinking to 0.8 and fading in `ingredient_exit_ms` 200 (`quad_in`); a single grounded dust puff of 4 motes at the bottom edge (no splash, even for a river stone). The goal icon in the HUD bumps (existing `goal_progress`, 120 ms). Blocking only 200 ms; the next `tiles_fell` starts as the exit finishes (not after the 90 ms settle), so stacked drops read as a chain.
- Budget: 4 motes; shake 3 px for cobblestone only, none for dish items.
- **RM:** no settle bounce, no press, exit is a 100 ms fade, no puff.
- **Cues:** `sfx_ingredient_land` (soft clunk, stone variant `sfx_stone_land`), `sfx_ingredient_exit`.

### 7.9 Goal complete and hint

- **Goal complete** (`goal_progress` with `completed`): the HUD goal chip does the existing bump (1.15, 120 ms, `back_out`), then a tick mark draws in 160 ms and a ring of 6 sparkle motes rises 20 px from the chip (non-blocking, never over the board). Once per goal, never repeated for `vine_limit` flips (it may drop out of complete again; tick fades out in 100 ms with no sparkle). Level-complete is the existing win flow. Budget 6 motes, no shake. RM: tick fades in 100 ms, no motes, no bump. Cue: `sfx_goal_complete` (and a quieter `sfx_goal_progress`).
- **Hint pulse** (R-145): M1 spec stands (700 ms, 1.08, looping). M2 additions: if the hinted swap involves a special or a combo, the special also does one small glow pulse (alpha 0 to 0.4 to 0, 700 ms in sync) so the player sees why that swap is good; a hint never involves a Whip or Wind. RM: static ring, unchanged. Cue: none (silent hint, A-20).

### 7.10 Timing summary and budgets

| Effect | Blocking ms | Peak particles | Shake px |
|---|---|---|---|
| Creation | 0 (rides the fall) | 6-8 | 0 |
| Arrow | 160-360 | 8 | 3 |
| Falcon | 240-350 | 10 | 0 |
| Qvevri Bomb | 280 | 22 | 5 |
| Tamada | 300-400 | 17 | 4 |
| Combo A | 540-710 | 40 | 6 |
| Combo B | 610 | 16 | 4 |
| Combo C | <= 960 | 24 + activations 0.7x | 6 |
| Combo D | 500-900 | 30 | 5 |
| Whip | 180-240 | 6 | 3-4 |
| Wind | 420-500 | 16 | 0 |
| Qvevri hit / break | 120 / 180 | 4 / 10 | 0 / 2 |
| Lock / floor | 180 | 3 / 2 | 0 |
| Vine telegraph / spread / cut | 0 / <= 300 / 180 | 0 / 3 / 4 | 0 |
| Ingredient exit | 200 | 4 | 0-3 |
| Goal complete | 0 | 6 | 0 |

Worst-case turn: swap 140 + combo C 960 + fall and a cascade 440 = about 1.6 s before `input_ready` (acceptable; special turns are the reward). The performance fallback (§5, halve particles after 10 slow frames) applies to all of the above; dust, motes and leaves go first, rings and outlines never.

### 7.11 Regional notes

Kakheti: vine leaves and tendrils only (no fruit juice). Kartli: dry clay dust, terracotta palette. Mtskheta-Mtianeti: river-stone dust is grey, a stone drop never splashes. Wool fibres and flour puffs remain M5 and need the cultural-lead check.

### 7.12 motion.json additions (proposed; existing keys unchanged)

| Key | Default | Unit |
|---|---|---|
| `special.arrow_ms_per_cell` | 25 | ms |
| `special.arrow_travel_cap_ms` | 200 | ms |
| `special.falcon_lift_ms` | 60 | ms |
| `special.falcon_ms_per_px` | 0.6 | ms/px |
| `special.falcon_flight_min_ms` / `falcon_flight_max_ms` | 240 / 350 | ms |
| `special.falcon_arc_tiles` | 1.5 | tiles |
| `special.bomb_crack_ms` | 60 | ms |
| `special.bomb_ring_ms` | 220 | ms |
| `special.burst_ring_ms` | 200 | ms |
| `special.burst_outline_ms` | 100 | ms |
| `special.burst_ripple_ms_per_step` | 12 | ms |
| `special.burst_ripple_cap_ms` | 150 | ms |
| `special.chain_wiggle_ms` | 80 | ms |
| `special.convert_stagger_ms` | 20 | ms |
| `special.convert_cap_ms` | 200 | ms |
| `special.glint_ms` | 120 | ms |
| `combo.merge_ms` | 140 | ms |
| `combo.merge_scale` | 1.4 | scale |
| `combo.wave_time_cap_ms` | 500 | ms |
| `combo.falcon_stagger_ms` | 80 | ms |
| `combo.ring_ripple_ms_per_ring` | 14 | ms |
| `combo.ring_ripple_cap_ms` | 300 | ms |
| `booster.whip_trail_ms` | 120 | ms |
| `booster.wind_sweep_ms` | 300 | ms |
| `booster.dim_ms` | 150 | ms |
| `booster.dim_alpha` | 0.10 | alpha |
| `blocker.crack_fade_ms` | 60 | ms |
| `blocker.shard_ms` | 260 | ms |
| `blocker.shard_travel_tiles` | 0.6 | tiles |
| `blocker.lock_open_ms` | 180 | ms |
| `obstacle.vine_sprout_fade_ms` | 150 | ms |
| `obstacle.vine_cut_flutter_ms` | 400 | ms |
| `obstacle.ingredient_item_bounce_px` | 6 | px |
| `obstacle.ingredient_press_px` | 6 | px |
| `obstacle.ingredient_press_ms` | 60 | ms |
| `goal.complete_tick_ms` | 160 | ms |
| `goal.complete_motes` | 6 | count |
| `extra.shake_min_gap_ms` | 400 | ms |
| `extra.shake_px_arrow` / `bomb` / `burst` / `combo_max` | 3 / 5 / 4 / 6 | px |
| `extra.particles_bomb` / `combo_a_max` / `combo_d_max` | 22 / 40 / 30 | count |
| `reduce_motion.outline_ms` | 120 | ms |
| `reduce_motion.effect_time_scale` | 0.5 | multiplier |

### 7.13 Assets the painter must deliver (names only; PLACEHOLDER_ prefix until final)

Sprites: `PLACEHOLDER_special_arrow_h`, `_arrow_v`, `_falcon`, `_qvevri_bomb`, `_tamada`; `PLACEHOLDER_fx_streak`, `fx_ring`, `fx_glow`, `fx_mote_sparkle`, `fx_mote_dust_clay`, `fx_mote_dust_grey`, `fx_mote_feather`, `fx_mote_leaf`, `fx_shard_clay_a/b/c`, `fx_wind_line`; `PLACEHOLDER_crack_qvevri_hp1`, `crack_qvevri_hp2`, `crack_floor_a/b`; `PLACEHOLDER_lock_overlay`, `lock_clasp_open`; `PLACEHOLDER_vine_overlay`, `vine_sprout`, `vine_half_left`, `vine_half_right`; `PLACEHOLDER_item_stone_a/b/c`, `ingredient_item_*` per region (cultural-lead list); `PLACEHOLDER_whip_arc`; `PLACEHOLDER_icon_tick`; `PLACEHOLDER_icon_special_label_*` (4, from UX). All in the shared particle/FX atlas, white or terracotta/green mono source so they can be tinted; no text baked in.

### 7.14 Sound cue names (for the audio designer's cue sheet, names only)

`sfx_special_create` (+ `_arrow`, `_falcon`, `_qvevri`, `_tamada`), `sfx_arrow_fire`, `sfx_falcon_launch`, `sfx_falcon_hit`, `sfx_qvevri_burst`, `sfx_tamada_burst`, `sfx_combo_area`, `sfx_combo_burst_burst`, `sfx_combo_convert`, `sfx_combo_falcon`, `sfx_whip_crack`, `sfx_wind_gust`, `sfx_qvevri_hit`, `sfx_qvevri_break`, `sfx_lock_open`, `sfx_floor_crack`, `sfx_vine_sprout`, `sfx_vine_grow`, `sfx_vine_cut`, `sfx_ingredient_land`, `sfx_stone_land`, `sfx_ingredient_exit`, `sfx_goal_progress`, `sfx_goal_complete`. Rate limit: one cue per name per 60 ms, at most 4 cues overlapping.

## 8. Open points

- `time_scale` semantics (multiply duration by 0.5) to be confirmed with `game-developer`.
- Particle and shake values need on-device checking; flagged `PLACEHOLDER`.
- M2 numbers (§7) all PLACEHOLDER; owner review of the combo table (match-rules R-097) may change class groupings in §7.3.
- Regional VFX themes (flour puff, wool fibres) wait for the cultural-lead check in M5.
