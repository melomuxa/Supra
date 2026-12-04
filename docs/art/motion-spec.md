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

Not in M1 (see M2 preview): `combo_activated`, `special_activated`, `special_created`, `booster_used`.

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

## 7. M2 preview (PLACEHOLDER, to refine)

All VFX must respect `owner-spec-review.md` §E: no liquid, no vessels with drinks, no toasting.

- **Arrow / ისარი line special:** a quick streak travels along the row or column at 25 ms per cell, each tile popping as it is passed; short trail, 1 shake tick.
- **Falcon / მიმინო:** the bird arcs from its cell to the chosen target in 350 ms along a bezier with a small feather trail; the target pops on arrival; the previous wave waits for it.
- **Qvevri Bomb (clay-dust burst, no liquid):** the clay piece cracks (60 ms), then an expanding ring of terracotta dust and shard sprites over the 3x3, 220 ms, shake 5 px; dust only, no splash, no colour stains.
- **Tamada:** the host's face glows and a warm gold ring expands from the piece, then tiles of the target kind pop in a ripple by distance; hands open or holding bread, no vessel anywhere; never any raised horn.
- **Grapevine (spreading overlay):** green tendril grows over a cell in 300 ms; clearing it makes the leaves flutter away; spread is shown at the end of the turn, non-blocking.
- **Clay Qvevri (crate):** hit shows a crack decal and a dust puff; destroyed breaks into clay shards and dust, empty inside. Never shows liquid.
- **River Cobblestone (falling non-matchable):** falls with a heavier settle (bounce 8 px); on exit at the bottom it clunks once with a small splash-free dust puff.

## 8. Open points

- `time_scale` semantics (multiply duration by 0.5) to be confirmed with `game-developer`.
- Particle and shake values need on-device checking; flagged `PLACEHOLDER`.
- Regional VFX themes (flour puff, wool fibres) wait for the cultural-lead check in M5.
