# client — სუფრა (Godot 4.7, GDScript, static typing)

Pins: Godot **4.7.2**, GUT **9.7.1** (`.tool-versions`). Portrait, base viewport 390×844, stretch `canvas_items` + `expand` (UX tokens).

## Run the tests (headless, one line, from the repo root)

```
godot --headless --path client --import && godot --headless --path client -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json
```

The `--import` step is needed once on a fresh checkout so the `class_name` cache exists. Exit code 0 means every test passed. CI runs the same thing: `.github/workflows/tests.yml`.

Golden replays (the GDScript core vs the Python reference, event for event): after any change to `data/rules.json`, a level file or `docs/design/tools/sim.py`, regenerate the fixtures and review the diff:

```
python3 client/tests/tools/gen_golden.py [m1|m2|m3|all]
```

`m1` = every M1 level (format v2, no blockers) with specials off (`fixtures/golden_replays.json`); `m2` = specials, combos, boosters, blockers and obstacles (Qvevri, ingredients, Grapevine) on, every level file plus crafted demo boards (`fixtures/golden_replays_m2.json`, the demo level dicts are stored inside); `m3` = the M3 spawn bias and assist plan (`fixtures/golden_replays_m3.json`): real levels at a fail streak (A0 retry seed, A1 friendly seed, A2 bias, A3 bias + extra moves, the assist-off tutorial; the test also checks `AssistPolicy.plan` equals the reference's plan) and crafted bias boards (author bias, safe refill + weights, the `weights.max` clamp, logged overrides, wins with assist moves for R-072). `m1`/`m2` replays start with an empty plan (A0, file seed). The core's plan API: `Match3Game.start(lv, -1, plan)`, see `docs/tech/meta-layer.md`.

## M2 feature gates

`rules.json` `features.specials / boosters / blockers` are the shipped gates (the Team Lead flips them; **on since M2, 2026-12-04**). Tests that pin M1 behaviour pass explicit overrides (`rules.with_features(false, false, false)` / `{"features": {...}}`). Code and tests can override them per game without touching the file: `Match3Game.new(rules, {"specials": true, ...})` (like the reference's `Game(level, specials=...)`), `rules.with_features(s, b, bl)` for level parsing (S-20), and `GameScreen.feature_overrides` + `GameScreen.start_level_data(lv)` for the UI. The booster counts on screen come from the real `BoosterInventory` (`Meta.boosters`). A `GameScreen` without a `Meta` (view tests, dev tools) is a *sandbox*: no attempts, no saving, 2 of each booster per level.

## Play / screenshots

- Play in the editor or with `godot --path client`. You get the dev level list (the M4 map replaces it) with the Golden Khinkali bar and the Settings gear on top; swipe or tap-tap to swap. Locked levels are disabled until the progress reaches them.
- **The meta layer is live.** `Main` owns the one `Meta` (save at `user://save.json`): starting a level opens an attempt (`Meta.start_attempt` -> `Match3Game.start(lv, -1, plan)`), every swap / whip / wind is recorded in the same frame, a win / fail / quit is settled through `Meta`. Fail flow, pause + quit confirm, S12 out of Khinkali, Settings and resume after a kill are all wired (spec: `docs/ux/m3-screens.md`). To try a resume: make one swap, kill the app (or the editor run), start again: you land on the board with the toast `ui.resume.toast`.
- **Debug flags** (user args after `--`; debug builds only for the dev ones): `--save=<path>` use another save file; `--unlock-all` open every level (`Meta.dev_unlock_all`, the flag is written to that save); the list shows `DEV: unlock all` and `DEV: +2 whip +2 wind` buttons (stand-in for the booster tutorial, D-320). Reset the game by deleting the save (`godot --headless` prints its `user://` path with `--verbose`; on macOS `~/Library/Application Support/Godot/app_userdata/`).
- Screenshot mode (needs a window, not `--headless`): `godot --path client -- --screenshots[=<absolute dir>]`. It runs on its own temp save with a `FakeClock` and a stub ad adapter (the player's save is untouched) and saves PNGs to `build/screens/` (git-ignored): level list (full / partial Khinkali bar), board, after-first-move, mid-cascade, result, fail popup state A and B, S12 (out, daily cap reached), pause (free / costly caption), quit confirm, resume toast, Settings (normal / extra large text). Add `--level=<region.city.NN>` to pick the level (e.g. `--level=kakheti.sagarejo.07` for the Grapevine).
- UI tests inject a `Meta` before the scene enters the tree: `main.meta = U.make_meta(tag)` (see `tests/unit/ui_helper.gd`: FakeClock + temp save + stub ads), then drive the real buttons.

## Layout

| path | what |
|---|---|
| `src/core/` | **Pure rules logic** (no Node, timer or rendering): `rng.gd` xorshift32, `board.gd`, `match_finder.gd` (groups, shapes, special + spawn cell), `game.gd` (commands swap / whip / wind / continue, turn resolution, activation chain, combos, Falcon targeting, crates / floor / locks, obstacles.md ingredients + Grapevine, shuffle, hint), `spawn_bias.gd` (M3 goal-aware spawn bias + the assist moves / bias maths shared with `AssistPolicy`), `events.gd` (§14 event list), `goals.gd`, `level_data.gd`, `rules_config.gd`, `piece.gd` |
| `src/view/` | `board_view.gd` (cells, floor layers, whip target mode), `tile_view.gd` (PLACEHOLDER_ shapes + special / crate / lock / vine markers, ingredient pebble), Grapevine telegraph mark in `board_view.gd`, `cell_flash.gd` (placeholder effect), `mask_layer.gd`, `swipe_input.gd`, `event_player.gd`, `motion_config.gd`, `view_defaults.gd` (**the one constants file** for missing-data fallbacks and placeholder art) |
| `src/ui/` | `main.tscn` / `main.gd` (owns `Meta`, navigation, Android Back, cold-start resume), level list (top bar, locks, dev buttons), game screen (HUD, booster bar, pause + quit confirm, win, fail popup A/B, resume replay), `khinkali_bar.gd`, `out_of_lives_popup.gd` (S12), `settings_screen.gd` (S13), `ad_button.gd`, `toggle_switch.gd`, `close_button.gd`, `popup_frame.gd`, `ui_toast.gd`, theme, screenshot mode |
| `src/services/` | data/CSV loading, `I18n` + `GameData` autoloads, UX tokens |
| `src/meta/` | M3 meta layer, pure logic (no nodes): `Meta` facade over the clock, atomic JSON save, Golden Khinkali lives, progress pointer, attempts with kill-resume by replay, assist policy, boosters, ads interface (stub until M5). Owned by `Main` (not an autoload; tests inject one). API, save format, rules and the UI contract: `docs/tech/meta-layer.md`. Tests: `tests/unit/test_meta_*.gd`, `tests/qa/test_qa_m3_*.gd` |
| `data/` | owned by designer / animator / cultural lead. Read-only for code |
| `assets/fonts/` | Noto Sans Georgian + Noto Sans (SIL OFL 1.1, licence files alongside) |
| `tests/unit/` | GUT tests. The `T-nnn` names map to `docs/design/match-rules.md` §15 |

## Rules for this code

- The core is deterministic: same level + seed + commands give the same events. Never draw randomness outside the two seeded streams. The view never draws.
- Numbers come from `data/*.json` and text from `data/i18n/strings.csv` (`ka` column only). The locale is fixed to `ka`. Never uppercase Georgian.
- `data/i18n/strings.csv.import` uses the `keep` importer on purpose. Godot's CSV translation importer would treat the `notes` column as a locale, so we read the CSV with our own loader.
