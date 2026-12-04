# client — სუფრა (Godot 4.7, GDScript, static typing)

Pins: Godot **4.7.2**, GUT **9.7.1** (`.tool-versions`). Portrait, base viewport 390×844, stretch `canvas_items` + `expand` (UX tokens).

## Run the tests (headless, one line, from the repo root)

```
godot --headless --path client --import && godot --headless --path client -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json
```

The `--import` step is needed once on a fresh checkout so the `class_name` cache exists. Exit code 0 means every test passed. CI runs the same thing: `.github/workflows/tests.yml`.

Golden replays (the GDScript core vs the Python reference, event for event): after any change to `data/rules.json`, a level file or `docs/design/tools/sim.py`, regenerate the fixture and review the diff:

```
python3 client/tests/tools/gen_golden.py
```

## Play / screenshots

- Play in the editor or with `godot --path client`. You get the dev level list (the M4 map replaces it), then swipe or tap-tap to swap.
- Screenshot mode (needs a window, not `--headless`): `godot --path client -- --screenshots[=<absolute dir>]`. It saves the level list, board, mid-cascade and result PNGs to `build/screens/` (git-ignored).

## Layout

| path | what |
|---|---|
| `src/core/` | **Pure rules logic** (no Node, timer or rendering): `rng.gd` xorshift32, `board.gd`, `match_finder.gd`, `game.gd` (commands, turn resolution, shuffle, hint), `events.gd` (§14 event list), `goals.gd`, `level_data.gd`, `rules_config.gd`, `piece.gd` |
| `src/view/` | `board_view.gd`, `tile_view.gd` (PLACEHOLDER_ shapes), `mask_layer.gd`, `swipe_input.gd`, `event_player.gd`, `motion_config.gd`, `view_defaults.gd` (**the one constants file** for missing-data fallbacks) |
| `src/ui/` | `main.tscn`, level list, game screen (HUD, pause, win/lose), theme, screenshot mode |
| `src/services/` | data/CSV loading, `I18n` + `GameData` autoloads, UX tokens |
| `src/meta/` | empty until M3 (progress, lives) |
| `data/` | owned by designer / animator / cultural lead. Read-only for code |
| `assets/fonts/` | Noto Sans Georgian + Noto Sans (SIL OFL 1.1, licence files alongside) |
| `tests/unit/` | GUT tests. The `T-nnn` names map to `docs/design/match-rules.md` §15 |

## Rules for this code

- The core is deterministic: same level + seed + commands give the same events. Never draw randomness outside the two seeded streams. The view never draws.
- Numbers come from `data/*.json` and text from `data/i18n/strings.csv` (`ka` column only). The locale is fixed to `ka`. Never uppercase Georgian.
- `data/i18n/strings.csv.import` uses the `keep` importer on purpose. Godot's CSV translation importer would treat the `notes` column as a locale, so we read the CSV with our own loader.
