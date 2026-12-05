# Meta layer — API, save format, rules (M3 wave A)

Owner: `game-developer` · 2026-12-05 · Code: `client/src/meta/` · Tests: `client/tests/unit/test_meta_*.gd` and QA's `client/tests/qa/test_qa_m3_*.gd`. Fixes after QA's M3 report (bugs 008-012, X3-X6, X11): 2026-12-05.
Pure logic (RefCounted, no nodes, no timers). Every time is passed in from an injectable `Clock` (`FakeClock` in tests and for the QA time tool). Numbers come from `economy.json` (`EconomyConfig`) and `rules.json` `assist` (`RulesConfig`). `Main` owns the one instance (wave B2); it is injectable: set `main.meta` before the scene enters the tree.

## API (facade `Meta`)

| call | what |
|---|---|
| `Meta.load_from(path = "user://save.json", clock = null, ads = null)` | loads data files + save; `Meta.create(path, clock, economy, rules, journey, ads)` injects everything |
| `load_status` | `ok` · `recovered_tmp` · `from_backup` · `fresh` · `fresh_corrupt` · `newer_version` (UI shows a message for the last two) |
| `lives_now()`, `seconds_to_next_life()`, `can_start_round()` | Golden Khinkali, computed on read |
| `plan_attempt(lv)` → `{assist, run_seed, base_seed, assist_extra, bias_extra, moves, assist_moves, hint_idle_ms}` | frozen assist plan (R-321/R-324) = sim.py `plan_attempt` + what `Game(level, seed, assist)` derives; `bias_extra` is the **effective** e = min(extra_max, level `goal_bias` + `assist_extra`) (R-315), `moves` = file moves + `assist_moves` |
| `start_attempt(lv)` | `{}` if no Khinkali, level locked, or an attempt is still open; `{"error": "save_failed"}` (`Meta.ERR_SAVE_FAILED`) while the last save failed and a retry save fails too (show a message); else the attempt incl. the plan and `data_hash` — start the core with **`Match3Game.start(lv, -1, attempt)`** |
| `Match3Game.start(lv, seed_override = -1, plan = {})` (core) | reads `run_seed`, `assist`, `bias_extra`, `assist_moves` from `plan` (missing keys: file seed, A0, derived from `assist` like the reference); other keys ignored, so the plan, the started attempt and a stored attempt can all be passed as is. `{}` = no assist (the author's `goal_bias` still applies). `level_started` carries `assist, seed, base_seed, bias_extra, moves` (R-324) |
| `AssistPolicy.hint_idle_ms(assist)` | view-only hint delay for the attempt's assist level (rules.json `assist.hint_idle_ms_by_level`; R-145 stays pure) |
| `record_command(cmd)` | after every accepted core command: `{"cmd":"swap","from":[x,y],"to":[x,y]}`, `{"cmd":"whip","cell":[x,y]}`, `{"cmd":"wind"}`; a booster is spent in the same save |
| `level_lost()` · `leave_fail_screen()` · `quit_attempt()` · `win_attempt(score, stars)` | attempt end; `win_attempt` returns `{log, progress, grants}` |
| `resume_attempt(lv = null)` | stored mid-level attempt or `{}`; pass the level loaded for the stored `level_id` to check the data fingerprint. `{"status": "dropped_updated"}` (data changed) or `{"status": "dropped_too_long"}` = dropped as a free quit, show a message (see Resume) |
| `drop_unreplayable()` | the level can no longer be loaded: free quit, returns `{"status": "dropped_updated"}` |
| `finish_if_replay_ended(game_status, score, stars)` | after replaying a resumed attempt: `won` -> `win_attempt` (`{"status":"won","result":{...}}`), `lost` -> fail-screen state (`{"status":"lost"}`), `playing` -> `{}` and the attempt stays open |
| `ad_eligible(kind)`, `can_offer_ad(kind)`, `request_rewarded(kind, on_done)` | kinds `extra_moves` / `free_life`; outcomes `rewarded · declined · failed · offline`; on `extra_moves` rewarded the caller then runs `Game.continue_level()`. One ad at a time: a request while one is pending returns false; `on_done` is called at most once; a rewarded ad whose reward could not be applied (attempt left the fail screen, cap reached) is reported as `failed`, never `rewarded` |
| `ad_in_flight()`, `cancel_pending_ad()`, `ads_left_today()` | disable both ad buttons while in flight; cancel when the adapter died (a late callback is then ignored); `ads_left_today()` = daily cap − used today on the device's local day (−1 = no cap; it says nothing about max Khinkali) |
| `last_save_ok` | false after a failed write until a later write succeeds |
| `grant_tutorial_booster("whip"/"wind")`, `boosters.count(id)` | one-time grants |
| `dev_unlock_all()`, `dev_grant_boosters(n)` | **debug builds only** (no-ops in release; added in wave B2): open every level (`journey_complete`, saved) / +n of each booster up to the cap. They stand in for the booster tutorial level until M4 (D-320); the list's `DEV:` buttons and `--unlock-all` call them |
| `set_setting(key, value)` | `sound, music, haptics, reduce_motion, assist_enabled (default true), text_size (normal/large/xlarge)` |
| signals | `lives_changed(lives)`, `progress_changed`, `boosters_changed`, `save_failed(reason)` |

Parts: `Clock`/`FakeClock`, `SaveService`, `LivesService`, `ProgressState`, `AttemptService`, `AssistPolicy` (static, pure), `SettingsState`, `BoosterInventory`, `AdsService` (interface) + `StubAdsService`, `EconomyConfig`.

## Save format (`save_version` 1, JSON)

```json
{ "save_version": 1, "saved_at": 1800000000,
  "lives": {"lives": 2, "regen_anchor_ts": 1800000000, "ad_day": 20833, "ad_count": 1},
  "progress": {"pointer": {"region": "kakheti", "city": "sagarejo", "round": 3}, "journey_complete": false,
               "levels": {"kakheti.sagarejo.01": {"stars": 3, "best_score": 5400, "wins": 1, "attempts": 2, "fail_streak": 0}},
               "cities_done": ["kakheti.sagarejo"], "regions_done": []},
  "settings": {"sound": true, "music": true, "haptics": true, "reduce_motion": false, "assist_enabled": true, "text_size": "normal"},
  "boosters": {"counts": {"whip": 1, "wind": 0}, "claimed": ["tutorial_whip", "city_first_complete:kakheti.sagarejo"]},
  "attempt": null,
  "attempt_log": [ {"level_id": "...", "attempt_no": 1, "fail_streak": 0, "assist": 0, "run_seed": 1001, "effective_moves": 21,
                    "bias_extra": 0, "result": "won|lost|quit", "moves_used": 14, "stars": 2,
                    "ad_extra_moves_used": false, "ad_life_used": false} ] }
```
`attempt` (when open, ≥ 1 command): `data_hash` (16 hex of the level content + the rules values the core reads; assist data excluded), `level_id, attempt_no, fail_streak, assist, run_seed, base_seed, effective_moves, bias_extra, assist_moves, hint_idle_ms, state (playing|lost_pending), swaps, commands[], ad_extra_moves, ad_life_used`. `attempt_log` keeps the last 200 (INT-J05). Every value is clamped on load (lives never above max, counts never above the cap).

**Write** (atomic): `save.json.tmp` written and read back → old `save.json` renamed to `save.json.bak` (only if it was valid) → tmp renamed over `save.json`. **Load:** main → tmp (only when main is missing = killed between the renames) → `.bak` → fresh. Missing/empty/garbage/truncated files never crash. A **newer** `save_version` (downgrade, INT-E08) plays from `.bak` or fresh and the service turns **read-only**, so the newer file is never overwritten. A fresh save after total corruption starts at max Khinkali, like a new install (no exploit: it also loses all progress). Falling back to `.bak` can return the state of one save earlier (at most one Khinkali). Migration hook: `SaveService._migrate_step(doc, v)`; bump `SAVE_VERSION`. QA fault injection: `save_service.crash_at = "after_tmp" | "after_bak"`.

## Rules

**Khinkali** (Q14, Q35): `lives` + `regen_anchor_ts`. Below max, +1 per `regen_minutes` measured from the anchor, computed on read, so closed time counts; partial progress is kept; capped at max. At max there is no timer: it starts at the moment a life is lost from max. −1 only on a fail, from round 1.
**Clock:** unix seconds only, so DST/time zones never touch the timer. **Backwards:** while lives < max, an anchor in the future (`anchor > now`) is re-anchored to `now` (in `refresh`, `seconds_to_next_life`, `lose_life`; `lives_at` reads it as `now`): the partial interval is lost and **no life is gained**. A backwards clock never grants anything and never freezes the timer for more than one interval. **Forwards: cannot be detected offline — accepted limitation** (below); it can fill up to max, never beyond.
**+1 Khinkali ad** (Q36): only below max, at most `daily_cap` per day; the day is the device's local calendar day (`daily_cap_period`), stored as `ad_day`; a clock or time zone moved back never resets the counter, only a later day does.
**Attempts** (Q14b, R-320): the *first move* is the first swap (boosters before it are recorded but quitting stays free). Quit before it: free, streak unchanged, not logged. Quit after it: fail. `level_lost` shows the fail screen without a charge; leaving it without the +5 ad is the fail (−1, streak +1); the +5 ad continues the same attempt once (`ads.extra_moves.per_round`); losing again is a fail. A win (also after the ad) resets the streak, keeps the best stars/score, advances the pointer if it was the pointer round; losing never moves the pointer back. One charge per attempt at most.
**Assist** (m2-specs §3): plan computed once at start from the per-level `fail_streak`; `assist.enabled: false` on the level, tutorials, or the player's switch off ⇒ file seed, A0. Retry seeds per R-325 (integer rate compare, Python half-to-even rounding; empty friendly class → neutral; empty → file seed). Ads never read or change it (R-327). The core applies the plan: spawn bias in refills only (R-311..R-316, `SpawnBias`), assist moves added to the start and excluded from the R-072 leftover bonus. `test_spawn_bias_assist.gd` checks `AssistPolicy.plan` / `Meta.plan_attempt` against a table computed with sim.py for every level × streak 0..7 × switch; `golden_replays_m3.json` replays assisted runs event for event.
**Boosters** (Q23): earned only; cap per booster `inventory_cap`, excess lost and reported by `grant()`; `tutorial_*` once, `city_first_complete` once per city on the first boss (last round) win, `region_first_complete` once per region.

## Resume after a kill (Team Lead decision, 2026-12-05)

An attempt with ≥ 1 command is autosaved after every turn as `(level_id, run_seed, assist plan, commands[])`. A killed or OS-evicted app resumes by **replaying the commands through the deterministic core** (wave B/UI): no Khinkali is lost by the kill and none is dodged — quitting the resumed attempt still costs one, and a kill on the fail screen resumes onto the fail screen. Booster spends and Khinkali changes go into the same atomic save as the command. A kill before the first command is a free quit (nothing stored). **Data fingerprint:** the stored attempt carries `data_hash`. `resume_attempt(lv)` compares it with the level just loaded; a mismatch (an app update changed the level or the rules values the core reads) ends the attempt as a **free quit** (no life lost, streak unchanged) and returns `{"status": "dropped_updated"}`. A stored `commands[]` over 300 is dropped the same way on load (`dropped_too_long`); `record_command` refuses the 301st. `drop_unreplayable()` is never a player action. **What the hash covers (decision, wave B1):** the level content incl. `spawn.goal_bias`, and every rules value the core reads incl. `spawn_bias` (`extra_max`, `min_need`, `max_lift_pp`: the R-314 cap runs per refill). It **excludes** the level's `assist` block (enabled, seed pool) and rules.json `assist`: the stored attempt freezes the plan derived from them (`run_seed, assist, bias_extra, assist_moves`) and the replay starts the core with that stored plan, so an update that only re-measures a seed pool does not drop open attempts. Tested in `test_spawn_bias_assist.gd`.

## Accepted limitations (Team Lead rulings, 2026-12-05)

- **Clock forward (X1, bug 008):** a forward clock refills lives and can start a new ad day; the ad counter keeps one day slot, so forward-then-back can exceed the daily cap on the older day. Offline game, lives are not sold. Revisit with a server time check if the backend is ever built.
- **Ad day = the device's local day (X9):** travelling across time zones can move the cap day. `Meta` sets the UTC offset from the `Clock` on load and before every ad call.
- A save restored by an OS backup (X8) or a kill between the core accepting a swap and `record_command` are not detectable; see the UI contract for the second.

## UI contract (wave B)

1. **`record_command` in the same frame as the accepted core command**, before any animation. A kill between the two loses that swap (a free undo). If it returns false (refused / over the cap), stop the round.
2. **After a resume replay**, call `finish_if_replay_ended(game.status, game.score, game.stars)`: a replay can end `won`/`lost` while the stored state is still `playing` (killed before `win_attempt` / `level_lost`); left alone it blocks every level and quitting would charge a won game. Show the win / fail screen from its result.
3. **Back / Home** on a round with no command must call `quit_attempt()` (free, safe with no command or no attempt); otherwise `start_attempt` stays refused until restart.
4. **Plan applied identically on start and on replay:** start with `game.start(lv, -1, meta.start_attempt(lv))` and resume with `game.start(lv, -1, meta.resume_attempt(lv))`, then the stored `commands`. Never set `moves_left` or the seed by hand. The hint timer uses `AssistPolicy.hint_idle_ms(attempt["assist"])`.
5. **Ads:** disable both ad buttons while `ad_in_flight()`; on `extra_moves` call `Game.continue_level()` only for outcome `rewarded`.
6. **Booster spend** and the command are one atomic save; a spent booster is not restored if the replay later fails (accepted).
7. **`start_attempt` errors:** `{"error": "save_failed"}` -> show the save-failed message and do not start; `resume_attempt` `status` -> show the "level was updated" message.

## How the UI wires it (wave B2)

`Main` owns the `Meta`; `GameScreen.meta` is injected (null = sandbox for view tests). Start = `start_attempt` -> `Match3Game.start(lv, -1, plan)`; refusals: no Khinkali -> S12, `save_failed` -> toast `ui.error.save_retry`. Swap / whip / wind -> `record_command` right after the core accepts it, before `_player.play`; if it returns false the round is stopped (`round_broken`, toast `ui.error.generic`, input off, leaving still works). Win -> `win_attempt`. Out of moves -> `level_lost()`, then fail popup state A when `can_offer_ad("extra_moves")` else state B straight away; state B is drawn only after `leave_fail_screen()` returned (the charge is saved first); the ad path calls `continue_level()` only on `rewarded`. Pause: Resume / Settings / Leave (no Retry); Leave before the first swap = `quit_attempt()` at once, after it = S27 confirm then `quit_attempt()`. `Main.show_list()` ends any still-open attempt through `quit_attempt()` as a safety net. Cold start: `resume_attempt()` -> `resume_level_data` replays the commands headlessly, `finish_if_replay_ended`, draws the board from a fresh `level_started` snapshot; drops (`dropped_updated` / `dropped_too_long`) show `ui.error.generic` and the list. Known gap: the Grapevine telegraph mark of a resumed board is not drawn until the next vine event (the vine pieces themselves are).
