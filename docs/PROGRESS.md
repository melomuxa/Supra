# Progress

**Current milestone:** **M3 Golden Khinkali + saving ✅ built (2026-12-05)** — lives, 20-min regeneration, save/resume, fail streak + assist, ads stub, Settings, all wired into the UI and checked by touch on the iOS Simulator; QA GO for the logic and default-size screens. **Waiting on the owner's phone** (`docs/qa/m3-device-runsheet.md`) and on the owner's proofreading of the new Georgian strings (`docs/content/proofreading-m3.md`). **Next:** M4 map of Georgia + launch levels (start with the cultural-lead research for Kartli and Mtskheta-Mtianeti and the Q42 boss-host check).
**Play it on the Mac:** `godot --path client` (from the repo root; debug builds show two DEV buttons on the list). **iOS Simulator:** `docs/tech/mobile-builds.md`. **Run all tests:** see `client/README.md` (GUT suite + 117 Python rule tests; counts in the M3 session log below).
**Plan:** [TECHNICAL_PLAN.md](TECHNICAL_PLAN.md) · **Owner decisions pending:** [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md) · **Game spec:** [design/owner-spec.md](design/owner-spec.md)

## Milestones
| Milestone | Status |
|---|---|
| M0 Kickoff — team, engine, first docs | ✅ Done 2026-12-03 |
| M1 Core gameplay (placeholders) | ✅ Done 2026-12-04 — 101/101 tests, soak + bot clean, 4 minor (S4) bugs; **iOS Simulator run done 2026-12-04** (found + fixed a touch bug, regression test added, 3 device sizes checked); owner playtest pending |
| M2 Specials and launch obstacles | ✅ Done 2026-12-04 — 4 specials + 11 combos, 2 boosters, 3 launch obstacles, 215 GUT + 100 rule tests, GDScript = Python reference (11,013 golden events), QA GO; owner answered Q34, Q38–Q43; device checks pending |
| M3 Golden Khinkali + saving | ✅ Built 2026-12-05 — meta layer (save, lives, progress, attempts, assist, settings, ads stub, booster inventory), assist + spawn bias ported to the core (golden parity), Khinkali bar / fail flow / S12 / Settings / resume in the UI; QA GO for logic; **phone check pending**, Android not set up (T3) |
| M4 Map of Georgia + the ~110 launch levels (3 regions) | ⏭ next |
| M5 Art, audio, rewarded ads | ⏸ |
| M6 Release prep | ⏸ |

## Status by area
| Area | Role | Latest deliverable | Status |
|---|---|---|---|
| Game spec | Owner | `docs/design/owner-spec.md` — 12 regions, 43 cities, 430 rounds, specials, Khinkali lives | ✅ Received 2026-12-03 |
| Technical plan | Team Lead | `docs/TECHNICAL_PLAN.md` v1 | ✅ Done |
| Team & rules | Team Lead | `CLAUDE.md`, 9 role agents | ✅ Done |
| Engine / tools | Owner + Team Lead | Godot 4.7.2 (Homebrew), local git, GUT 9.7.1 chosen | ✅ Done |
| Game design | game-designer | GDD v0, match rules v0.1 (R-001..R-152 + event list), level schema + 3 levels, economy v0, Python reference sim (57 rule tests pass), bot, level validator | ✅ M3: spawn bias + assist in the Python reference (117 rule tests), level format v4 + seed pools for all 14 levels, M3 economy without free fails (D-310..D-320) |
| Content | cultural-lead | Kakheti, Adjara, Svaneti bibles; naming standard; strings ka/en (75 keys); sensitivities | ✅ P0 done — ~54 facts + 14 spellings UNVERIFIED · M3: 23 new Georgian strings + owner proofreading list (`docs/content/proofreading-m3.md`) |
| UX/UI | ux-ui-designer | Flows, 28 screens, clickable prototype, tokens, fonts | ✅ M3 delta `docs/ux/m3-screens.md` (Khinkali bar, two-state fail popup, S12, Settings, resume) · older flows F01/F02/F07/F11/F12/F14 and screens S02/S18–S20 still mention a language picker, shop and restart → clean up in M4 |
| QA | qa-tester | M1: coverage matrix, 20 extra tests incl. soak, bot run, test report, 3 S4 bugs | ✅ M1, M2, M3 QA done (M3: adversarial meta-layer tests + random-walk soak with real-core resume, UI layout audit at 360/375/390 pt, owner phone run-sheet `docs/qa/m3-device-runsheet.md`, bugs 008–018) |
| Backend | backend-developer | ADR-001 (Firebase behind own API), API contract, privacy notes | ✅ Done — **parked** (owner roadmap is offline) · M3 side job: ads spike `docs/tech/ads-spike.md` (AdMob via the Poing Studios plugin, one-day gate at the start of M5; Godot 4.7 support UNCONFIRMED) |
| Art | painter | — | ⏸ M4 (map), M5 (art) |
| Motion | animator | `motion.json` + motion spec v0 (M2 preview included) | ✅ M1 done |
| Audio | audio-designer | — | ⏸ M5 |
| Client | game-developer | Godot project: pure core, view, input, HUD, win/lose, dev level list, Georgian strings, CI workflow, screenshot mode · M2 specials/obstacles · M3 meta layer (`src/meta/`), assist + spawn bias in the core, Khinkali bar, fail flow, S12, Settings, cold-start resume, `SafeArea` | ✅ M1–M3 built; M3 layout fixes for xlarge text / small phones done |

## Session log

### 2026-12-03 — Session 1: team setup, kickoff wave 1, owner spec
**Setup**
- Created the studio: `CLAUDE.md` and 9 role agents. Owner chose **Godot 4**; installed 4.7.2 via Homebrew; local git repo + `.gitignore` (nothing committed).
- Owner set Team Lead rules: explicit model + effort per task, docs updated after every session (in `CLAUDE.md`).

**Kickoff wave 1** (parallel; started before the effort rule — default effort)
| Role | Model | Result |
|---|---|---|
| qa-tester | sonnet | ✅ `docs/qa/` — GUT 9.7.1 pinned to Godot 4.7.2; ~110 interruption cases; device matrix; release checklist |
| backend-developer | opus | ✅ `docs/tech/` — Firebase behind our own `/v0` API, ~$0 up to 10k DAU; now parked |
| ux-ui-designer | sonnet | ✅ `docs/ux/` — 16 flows, 28 screens, browser-checked prototype; 7-column cap; Noto Sans Georgian |
| cultural-lead | opus | ✅ `docs/content/` — 3 region bibles with sources; 140-term naming standard; 75 ka/en strings; PEGI warning on alcohol |
| game-designer | sonnet | ✅ `docs/design/` — GDD v0, match rules v0.1 with test IDs, level schema + 3 levels, economy v0; Python reference sim with 57 passing rule tests, bot (example pass rates in band), level validator. Drafted before the owner spec: 9×9 board, 30-level regions, coins/IAP proposals → all reconciled in M1. Delta vs owner spec already noted in `decisions.md` |

**Owner spec received** — `docs/design/owner-spec.md` ("Tastes & Colors of Georgia"). Team Lead analysis:
- Scope: 12 regions, 43 cities, **430 levels**, 72 tile designs, 11 regional obstacles, 4 specials, 2 free boosters, map with fog and 43 landmarks.
- Designer draft vs owner spec: line/bomb/colour specials map to Dagger/Qvevri Bomb/Tamada; **Falcon (2×2) is new**; Qvevri Bomb is **3×3** (draft: 5×5); boosters become Chokha Whip + Mountain Wind (no move cost). Crate/lock/floor primitives already cover 6 of the 11 obstacles.
- Gaps found: booster economy, Chili Pepper and Sea Wave rules, quitting vs lives, boss host count, a likely cultural error ("Krimanchuli horn"), "Dagger" name collision, alcohol items vs age rating, launch scope.
- Backend **parked** (nothing in the owner roadmap needs a server).

**Docs written/updated:** `TECHNICAL_PLAN.md` (new), `OPEN_QUESTIONS.md` (renumbered by milestone; Q2, Q3, Q4, Q14, Q18, Q20 answered from the spec; Q23–Q30 new), `CLAUDE.md` (title, source of truth, milestones, data ownership, tech table), `docs/design/owner-spec.md` (copy of the owner file).

**Notes for M1**
- Never auto-uppercase Georgian strings (Mtavruli glyph gaps).
- Copy UX's game-design decisions into `docs/design/decisions.md` (designer reconcile task).

**Owner answers (2026-12-03)**
- Q1 alcohol: keep Qvevri/Kantsi/Tamada as cultural objects, no drinking shown; replace the Wine goblet.
- Q15 board: max 8 × 9. Q23 boosters: earned only, no currency. Q14b quitting: free before the first move, a fail after it.
- Q29: rename the 4-in-a-row special (Kartli tile keeps "Dagger"). Q24: Team Lead's Chili/Sea Wave proposals, owner reviews before build. Q28: cultural lead replaces "Krimanchuli horn". Q21: informal შენ. Q17: "Adjara".
- Q6: iOS 16 / Android 9. Q12: private GitHub + Actions (owner creates the repo — action T1). Q13: owner's own phones.
- **Q30: launch with 3 regions** (Kakheti, Kartli, Mtskheta-Mtianeti — ~110 levels); the other 9 as updates (new M7). Q25: 12 boss hosts. Q26: art by illustrator + AI-tool mix. Q19: collection album — yes.
- Effect on the plan (TECHNICAL_PLAN v1.1): only Grapevine, Clay Qvevri and River Cobblestone are needed for launch; Sea Wave and Chili move after launch; the launch art set is ~40 pieces + the map.
- Still open, none blocking M1: Q27 (music), Q22 (Georgian proofreader), Q5 (tablets), Q1-age, Q16 (markets), Q10 (analytics).
- **Controlled randomness review** (owner asked about 5 grid-controller systems): no-initial-match fill ✅ and deadlock detection + auto-shuffle ✅ are already specified (R-021–R-023, R-140–R-144); data-driven JSON levels ✅ need extending for the owner spec; weighted spawning ⚠️ partial (uniform + `safe` refill only); DDA ❌ ruled out by the designer's draft → help-only assist proposed (Q33). Recorded as TECHNICAL_PLAN §2a (v1.3) and folded into the M1–M4 tasks.
- **M1 wave 1 — cultural lead done:** `docs/content/owner-spec-review.md` (all 12 regions checked; 21 new UNVERIFIED items), `client/data/i18n/strings.csv` (moved there; 137 strings incl. all M1 UI text), 11 launch-city landmarks (avoiding Davit Gareji and the Stalin Museum). Owner then chose: title **სუფრა**, 4-in-a-row special **ისარი**, and approved fixes F1–F4 (Kalti → დამბალხაჭო, Wine goblet → კეცი, Krimanchuli horn → ლელოს ბურთი, Vardzia → Aspindza). Team Lead applied them to strings.csv, CLAUDE.md, TECHNICAL_PLAN and OPEN_QUESTIONS, and messaged the designer about the dambalkhacho tile id.
- **M1 wave 1 — game designer done:** match rules **v0.2** (owner specials incl. Falcon from 2×2, 3×3 Qvevri Bomb, boosters, hint R-145, weighted draw), level format **v2** (`client/data/levels/<region>/<city>/round_NN.json`, `spawn` block), `client/data/` rules/regions/tiles/economy, **10 M1 levels** (Sagarejo, Gurjaani, Sighnaghi rounds 1–3 + Telavi round 1), no-currency economy. **Team Lead re-ran: 71/71 rule tests pass, 10/10 levels valid.** Casual bot pass rates 0.85–0.94 (in band); with specials on they reach 1.00 → retune moves in M2. Score per piece raised to 20 so the owner's "3,500 in 20 moves" target means something; Sagarejo 1 has 25 moves (tutorial band). Sighnaghi 2 opening seed is slightly easier than its average (0.99 vs 0.90). New owner questions Q34–Q37.
- **M1 wave 2 started:** developer (opus/high), animator (sonnet/medium), UX (sonnet/low) in parallel; Team Lead fixed the `motion.json` key contract in both the developer's and animator's briefs.
- **M1 wave 2:** animator ✅ `client/data/motion.json` + `docs/art/motion-spec.md` (typical turn with one cascade ≈ 1.07 s; all timings PLACEHOLDER). UX ✅ flows/screens/prototype updated to the owner decisions (Georgian only, Khinkali bar, boosters, +5-moves ad, album, no shop); `ui-kit.md`/`tokens.json`/accessibility doc still show the old board and shop → next UX pass. Flag for QA: 8-column tiles are ~41 pt on 360 pt phones. Developer stopped by a usage limit mid-task; on 2026-12-04 the Team Lead checked the work (core logic, services, GUT 9.7.1, Noto fonts, 57 tests: 55 pass, 2 fail; data files untouched; no network calls in scripts) and resumed the same agent.
- **M1 developer done (2026-12-04):** Godot project in `client/` (pure `src/core`, view, input, EventPlayer on `motion.json`, HUD, win/lose, dev level list, Georgian-only strings, Noto fonts with OFL, app name სუფრა), `client/README.md`, `.github/workflows/tests.yml` (not run yet — no remote repo), screenshot mode. **Team Lead verified: 79/79 GUT tests (7,479 asserts) pass headless; core has no Node/Timer/await; screenshots show correct Georgian rendering.** Parity: all 10 starting boards equal the reference; the GDScript core matches 3,226 events from Python replays. Team Lead fixes: `ui.app_name` → სუფრა; UX tokens moved to `client/data/ux/tokens.json` (pointer at `docs/ux/tokens.md`) — tokens now load with no warning. Known difference: shuffle re-roll fallback reports changes against the pre-shuffle board (sim.py uses the last failed attempt) → designer aligns sim.py in M2. **Xcode is not installed** → iOS Simulator check moved to M3 (owner action T2).
- **M1 QA done (qa-tester, sonnet/medium):** 20 extra tests in `client/tests/qa/` → **99/99 pass**. Soak: 400 games / 8,849 turns on all 10 levels, invariants checked every turn, 0 violations; 30 replays matched; 1,397 shuffles on crafted 4×4 boards, 0 violations. Bot: no soft-locks, casual pass rates 0.85–0.94. Bugs (all S4): 001 QA tests not in the default GUT config — **fixed by Team Lead, default command now runs all 99**; 002 cheer text low contrast over the board; 003 gurjaani.03 one point above its band, sighnaghi.02 seed 9 points easier. Reports: `docs/qa/m1-test-report.md`, `docs/qa/m1-coverage.md`.
- **M1 exit:** core tests pass ✅ · GDScript = Python reference ✅ · bot no soft-locks ✅ · 10 levels playable on the Mac ✅ (all 10 headless; the real screen driven on gurjaani.02 — **owner playtest** is the final check) · iOS Simulator → moved to M3 (Xcode not installed, T2).

**Carry-over to M2**
- Developer: bug 002 (cheer text contrast); screenshot mode at narrow widths (360 pt); hint idle timer test hook.
- Designer: bug 003 (retune gurjaani.03, pick a better sighnaghi.02 seed — and retune all moves once specials are on); align `sim.py` shuffle re-roll reporting with the GDScript core.
- UX: update `ui-kit.md`, `client/data/ux/tokens.json`, accessibility doc to the owner decisions (8×9 board, no shop); stars depend on Q38.
- QA: test the 41–42 pt tile size on the owner's phone (M3, with the export pipeline).
- **Q32: everything the player sees is Georgian only** — no English option, no language switch. Applied to CLAUDE.md, the cultural-lead / UX / developer role files and TECHNICAL_PLAN v1.2. New Q31: the Georgian game title (cultural lead proposes options in M1).

**Next**
1. On the owner's go, M1 tasks per TECHNICAL_PLAN §7: designer reconcile (sonnet/medium) and cultural review of the owner item list (sonnet/medium) first, then developer core (opus/high), animator (sonnet/medium), QA (sonnet/medium), UX HUD delta (sonnet/low).
2. Owner answers the M1–M2 questions (Q1, Q14b, Q15, Q23, Q24, Q28, Q29 are the important ones).

### 2026-12-04 — Session 2a: first commit and Xcode (notes recovered from the main checkout)
- **First commit** `67fccb4` on `main` (430 files): studio setup, docs and the M1 client. Checked before committing: no secrets or keys (the "token" files are UX design tokens), caches and builds ignored, largest files are the fonts (~630 KB). Git author set **for this repo only**, on the owner's choice.
- **T2 ✅:** owner installed Xcode 27.2 (iOS 27.2 SDKs); the Team Lead downloaded the iOS 27.2 Simulator runtime on the owner's OK (8.3 GB, `xcodebuild -downloadPlatform iOS`); iPhone 18 Pro and iPhone 17 simulators boot.
- Owner started the M1 build on the Mac (Metal, Apple M5, no errors); playtest feedback pending. No agents used.

### 2026-12-04 — Session 2: iOS Simulator
Owner installed Xcode (T2 ✅). Team Lead (no agents used; opus-class work done directly) set up the iOS export pipeline and ran the game on the iPhone 18 Pro simulator.
- Downloaded Godot 4.7.2 export templates (1.28 GB, owner OK). **Finding:** the official iOS simulator template is Intel-only and the iOS 27 simulator rejects Intel apps → compiled an arm64 simulator template from the official 4.7.2 source (2.5 min, owner OK for the 47.7 MB source + scons in a virtualenv). Simulator builds have no Metal/Vulkan, so a `ios_simulator` feature tag switches the renderer to `gl_compatibility` for the simulator only.
- Added `client/export_presets.cfg` (iOS + iOS Simulator; placeholder bundle id `ge.supra.dev`, team id `0000000000`), `client/assets/PLACEHOLDER_app_icon.png` + `config/icon`, and `docs/tech/mobile-builds.md` (runbook + Android answer).
- **Bug found by the simulator and fixed:** full-screen `Main`/`GameScreen` Controls swallowed real touches, so the board ignored swipes on any touch screen (invisible with a mouse). `mouse_filter = IGNORE` on both (`client/src/ui/main.gd`, `game_screen.gd`). Verified: a swipe scores (120, moves 25→24, cascade plays); 99/99 GUT tests pass.
- Committed as 38b54dc (pipeline, touch fix, runbook).

### 2026-12-04 — Session 2b: touch regression test and device sizes
Team Lead, no agents (small, hard-to-delegate: needed the simulator).
- **Regression test:** `client/tests/unit/test_touch_input.gd` — synthetic `InputEventScreenTouch`/`ScreenDrag` through the real `Main` scene in a `SubViewport` (swipe and tap-tap each spend one move). It fails (2 of 101) against the old UI files and passes with the fix: **101/101**. Test technique (push_input, SubViewport, why not `Input.parse_input_event`) is in `docs/tech/mobile-builds.md`.
- **Checked on touch in the simulator:** pause → resume / leave, win → next level, lose → retry (iPhone 18 Pro); list + game + swipe on iPhone 17e and iPad mini. All fine. Level data used for the win/lose runs was edited temporarily and restored (git clean).
- **Findings:** bug 004 (S4) — level list does not scroll when a drag starts on a button (temporary list, replaced by the map in M4); the board uses only the top ~2/3 on tall screens (UX/M4); simulator is slow (software GL), so no performance conclusions.
- Not checked: 360 pt narrow width, real iPhone performance, Android (T3).
- **Next:** owner playtest of the 10 Kakheti levels (Q38 stars) and a go on M2 (specials + launch obstacles); decide bundle id (owner) before any device build.

### 2026-12-04 — Session 3: skills folder
Owner asked for a skills folder and for the designer to use the design skill. Team Lead (no agents; haiku-class edits done directly) created `.claude/skills/` with a copy of the owner's `frontend-design` skill (`SKILL.md` + `LICENSE.txt`, from `~/.claude/skills/`) and set `skills: frontend-design` plus a rule in `.claude/agents/ux-ui-designer.md` (plan → check against the brief → build → critique; keep portrait, Georgian only, the art bible and Godot-buildable tokens). `game-designer` is unchanged (rules, levels, economy — not visual). `CLAUDE.md` folder layout updated.

### 2026-12-04 — Session 4: M2 waves 1–2 (specials, boosters, launch obstacles)
Team Lead briefed four agents; each model/effort chosen per the CLAUDE.md table.
- **game-developer (opus/high), wave 1:** ported the whole M2 rule set that the Python reference already had — specials (Arrow, Falcon, Qvevri Bomb, Tamada), 11 combos, Falcon targeting, Chokha Whip, Mountain Wind, floor/crate/lock — with placeholder visuals, a booster bar (dev-only stub: 2+2) and UI touch tests. Found a spec/reference bug: the `shuffled` event positions were relative to the previous failed attempt (17 times in 19 replays).
- **game-designer (sonnet/medium), wave 1:** `docs/design/obstacles.md` (R-200..R-246): Clay Qvevri = crate hp 2, River Cobblestone + ingredient drop (one falling-piece primitive), Grapevine (spreads one cell per turn unless a vine was cut, one-turn telegraph, 25% cap); match rules v0.3, level format v3, Python reference + validator + 100 rule tests; 4 demo levels; retuned all 10 Kakheti levels for specials ON (moves −3..−5, 3 seeds; bug 003). Fixed the `shuffled` payload (D-219).
- **game-developer, wave 2:** goldens regenerated, obstacles ported (Qvevri, ingredients, Grapevine with telegraph/spread/cut/cap and vine goals), levels v3, demo levels moved into `client/data/levels/` (14 levels), **`features.specials/boosters/blockers` turned ON** (Team Lead decision), soak time limit made robust. **193/193 GUT**, M1 golden 3,031 events + M2 golden 7,982 events identical to the reference.
- **game-designer, wave 2 (spec only):** `docs/design/m2-specs.md`: boss orders (round 10), goal-aware spawn bias, DDA assist (A0–A3), Chili Pepper (Samegrelo) and Sea Wave (Adjara) proposals for the owner. D-300..D-308. New owner questions **Q39–Q43**. Designer follow-up fixed T-120/T-250 and the level-format wording (100/100 rule tests, 14 levels valid).
- **Team Lead checks:** re-ran GUT (193/193), the Python tests and the validator; ran the M2 build on the iOS Simulator (iPhone 18 Pro): level list shows 14 levels, Sagarejo 7 (Grapevine) and the booster bar render. **Finding:** the placeholder vine overlay is drawn as an X (crossed strokes) which the cultural rule forbids ("no cross-shaped vine") → developer asked to redraw it.
- **Known gaps:** the HUD shows obstacle goals only as `cur/target` numbers (goal icons come with art/UX); Kaspi 7 (Qvevri) bot pass rate 0.87 vs band ≥ 0.90 (mixed) — tune in QA; designer's specs mention validator S-31..S-40 and sim code for bias/boss orders: not built yet (M4 needs them); the dev booster stub and the level list are temporary.
- **Next:** QA pass (bot soak per obstacle, regression run, bug filing), animator VFX spec (in progress), cultural lead for the new Georgian strings and the boss hosts (Q42), owner review of Q34/Q39–Q43, then M3.

### 2026-12-04 — Session 4 (cont.): M2 QA pass
- **animator (sonnet/medium):** M2 effects spec in `docs/art/motion-spec.md` §7 (creation, activation, 4 combo classes, boosters, obstacles, reduce-motion, cue names, motion.json additions table §7.12, painter asset list §7.13). The developer adds the §7.12 keys later (on-device tuning).
- **developer follow-up (opus/high):** redrew the placeholder vine without crossing strokes (one stem, curl, three leaves) after the Team Lead's simulator check; new view test.
- **qa-tester (sonnet/medium):** `docs/qa/m2-coverage.md`, `docs/qa/m2-test-report.md`, 22 new tests (`client/tests/qa/test_qa_m2.gd`, `test_qa_m2_soak.gd`): **215/215 GUT**, 280 soak games / 5,818 commands, 0 invariant violations; bot on all 14 levels: all winnable (greedy ≥ 0.97), only Kaspi 7 under its band. **GO for the rules layer.** Bugs: 005 (Kaspi 7), 006 (vine cross, S2/P1, fixed + verified in code and by screenshot), 007 (HUD goal numbers), 001 and 003 verified.
- **designer follow-up (sonnet/low):** Kaspi 7 seed 2074 → 2076 (mixed 0.93, casual 0.78; D-309); Team Lead regenerated the golden replays (`gen_golden.py all`): **215/215 GUT, 100/100 rule tests, 14/14 levels valid**.
- **Not done / needs a device:** touch size at 41–42 pt, vine and telegraph readability, performance on low-end Android; Kaspi 7 stars not re-derived; four golden gaps (Falcon on a lock goal, Whip on a locked tile, Falcon with no targets, `no_moves`); no automated check of the difficulty bands (QA drafted `tests/bot_bands.py`, not in the tree).
- **Next:** commit M2; owner answers Q34, Q38–Q43; M3 (Golden Khinkali lives + saving, assist build, iOS device preset); cultural lead for the new Georgian strings and boss hosts.
- **GitHub:** owner created https://github.com/melomuxa/Supra.git (T1 ✅); Team Lead added the `origin` remote and pushed `main` (M1) and `claude/simulator-installed-72736e` (M2). `main` on GitHub is still at M1 until the branch is merged. CI runs on push: check the Actions tab.

### 2026-12-04 — Session 5: simulator speed
- Owner opened the exported project in Xcode and found the simulator very slow. Measured with `--print-fps`: **7–8 FPS** (software rendering at the full 1206×2622 px, even on the level list), plus two stale test copies of the app each using a full CPU core (stopped; their simulators shut down).
- Fix for simulator builds only: `window/stretch/mode.ios_simulator="viewport"` in `client/project.godot` → **25–28 FPS** with a level open. Details and the Xcode tips are in `docs/tech/mobile-builds.md`. Uncommitted.
- Real-device frame rate and idle CPU/battery stay an M5 check.

### 2026-12-04 — Session 5 (cont.): owner answers
Owner tested the game in Xcode ("I like it for a start") and answered every open question (details in the Answered table of `docs/OPEN_QUESTIONS.md`):
- **Design:** keep stars (Q38); levels tuned for specials ON (Q43); combo table kept (Q34); **assist switch "assist off" in Settings, default on** (Q41); Chili Pepper and Sea Wave designs approved for the post-launch updates (Q39, Q40); boss hosts (potter for Kartli, Khevsur elder for Mtskheta-Mtianeti) approved as working ideas, cultural lead verifies (Q42).
- **Differs from our recommendation:** **Q35 — no free fails: a Khinkali is lost on every failed round from round 1**, as in the owner spec. The M3 economy and tutorial must not assume free fails in Sagarejo.
- **Meta:** "+1 Khinkali" ad capped at 5 a day (Q36); album items unlock on finishing the city (Q37); tablets supported by scaling (Q5); general audience (Q1-age); library SFX + commissioned folk themes (Q27); the owner proofreads Georgian text (Q22); analytics decided at M6 (Q10).
- **Still open:** Q16 store markets and listing language (decide before M6); T3 Android Studio (owner: later, before M3 ends; the Team Lead reminds).
- **Next (M3):** developer — Golden Khinkali bar, 20-minute regeneration timer (continues while closed), save/resume at the round reached, fail streak and the assist, ads stub flows, assist switch in Settings; designer — M3 economy without free fails; UX — lives, out-of-lives and +5-moves screens, Settings; cultural lead — new Georgian strings and boss-host check (Q42); iOS device preset waits for the real bundle id and Apple account (owner).

### 2026-12-05 — Session 6: M3 Golden Khinkali + saving (Team Lead + 10 agent tasks)
Owner said "start wave 3" = the first M3 wave. Data prepared first by the Team Lead: the approved `assist` / `spawn_bias` blocks in `rules.json` (verbatim from `m2-specs.md`), the ad cap 5/day (Q36) in `economy.json`. Baseline before any agent: 215 GUT, 100 rule tests, 14 levels valid.

| Task | Role · model / effort | Result |
|---|---|---|
| Meta layer: save, lives, progress, attempts, assist inputs, settings, ads stub, booster inventory | game-developer · opus / high | ✅ `client/src/meta/` (13 files) + `docs/tech/meta-layer.md`; +85 tests |
| Spawn bias + assist in the Python reference, level format v4, seed pools, M3 economy | game-designer · sonnet / medium | ✅ 117 rule tests, 14 levels valid, D-310..D-320. Spent ~80 min polishing seed pools; the Team Lead time-boxed it after seeing a 6-round tuning loop on one level |
| M3 screens spec (Khinkali bar, fail flow, S12, Settings, resume) + cleanup | ux-ui-designer · sonnet / low, then haiku / low | ✅ `docs/ux/m3-screens.md`; old shop/language text replaced by pointers in S04/S08/S09/S11/S12/S13/S29, F05/F06 |
| 23 new Georgian strings, assist-switch wording, owner proofreading list | cultural-lead · opus / medium | ✅ `docs/content/proofreading-m3.md`; switch label **მცირე დახმარება** |
| AdMob plugin spike | backend-developer · sonnet / low | ✅ `docs/tech/ads-spike.md` (thin: no page fetch, much UNCONFIRMED; a 1-day gate at the start of M5) |
| QA of the meta layer (adversarial + random-walk soak) | qa-tester · sonnet / medium | ✅ GO with conditions; bugs 008–012, exploits X1–X12 |
| Fixes for bugs 009–012, small Meta APIs | game-developer · sonnet / medium | ✅ |
| Assist + spawn bias ported to the GDScript core, goldens regenerated | game-developer · opus / high | ✅ matches the Python reference event for event; new `golden_replays_m3.json` (16 replays); only Sagarejo 01–03 changed besides the 3 new `level_started` keys (Team Lead checked the diff) |
| UI wiring | game-developer · sonnet / medium | ✅ flow, `KhinkaliBar`, two-state fail popup, pause + quit confirm, S12, Settings, resume, debug-only DEV buttons; `dev_booster_stub.gd` removed |
| Safe-area fix + resume telegraph | game-developer · sonnet / low | ✅ `SafeArea` helper; found by the Team Lead on the iOS Simulator |
| QA of the UI layer, re-tests, owner run-sheet | qa-tester · sonnet / medium (resumed once after the owner's usage limit) | ✅ GO for logic and default-size screens; layout bugs 013/014/016/018 sent back |
| Layout fixes for xlarge text and small phones (bugs 013, 014, 016, 018) | game-developer · sonnet / medium | ✅ Khinkali countdown wraps; popups capped at a share of the safe area with the body scrolling and the buttons pinned in a footer; booster bar inside the bottom safe band; HUD title picks full title / compact bar / "დონე N" by width; screenshot-mode notch applied before the screens are built. The seven pended QA layout audits are active and pass (the "known defect" escape hatch in the audit was removed, so any finding now fails) |

**Team Lead checks:** re-ran GUT after each integration; verified the golden diff structurally; **ran the M3 build on the iPhone 18 Pro simulator with real touches** — new-player board (26 moves), swipe + cascade, kill the app mid-round → reopened on the same board with all 3 Khinkali, pause → costly-quit confirm → one Khinkali spent, countdown kept running while the app was closed. **Found a bug no headless test could:** the list's Khinkali countdown sat under the Dynamic Island → `SafeArea` fix, re-verified on the simulator. One full-suite failure of mine was a wall-clock budget in QA's soak test under load (not a defect) → QA removed the wall-clock assert.

**Decisions taken by the Team Lead (owner can veto; also in `docs/design/decisions.md` / `docs/tech/meta-layer.md`):**
- **A mid-level kill is not a fail.** The attempt is autosaved after every move as (level, run seed, assist, commands) and resumes by replaying them (D-310): the kill neither dodges nor causes a fail. If an app update changes the level, the attempt ends as a free quit (data fingerprint).
- Clock moved **backwards** → re-anchor the timer to now (no free life, never a long freeze); a **forward** clock refills Khinkali and can reset the ad day — accepted for an offline game with no purchases. The ad day is the local calendar day.
- Failed save → no new round starts (so a fail cannot be dodged). Stored move list capped at 300.
- Fail popup has two states in one frame (+5-moves ad offer, then the result); **no Retry in the pause popup**; costly quit asks for confirmation.
- Boss-host check (Q42) moved to M4 with the Kartli / Mtskheta-Mtianeti research.

**Findings for the owner (details in `docs/OPEN_QUESTIONS.md`):** (1) with no free fails (Q35) and a 20-minute regeneration, the casual bot loses about **10 Khinkali an hour** and a casual player runs dry after ~25 min — tight, not broken; the numbers are data and can be tuned after real playtests; (2) a second loss after the +5-moves ad costs a Khinkali (designer's D-313); (3) the first three Sagarejo rounds got a move buffer (26 / 20 / 22) so a new player rarely loses a Khinkali there (chance of ending at 0 fell from 19.7 % to 2.8 %).

**Known gaps / not done:** ads are a stub (AdMob is M5); the dropped-attempt toast reuses the generic error text (bug 015, needs one new Georgian string); no booster-tutorial levels exist yet (Sagarejo 4 and 5 arrive in M4, D-320) so debug builds have a DEV grant button; `sagarejo.07` is an accepted exception to the assist cap (D-319, M4 re-tune); Android not set up (T3); a device build needs a bundle id + Apple ID (T4); nothing tested on a real phone; reduce-motion crossfades and booster-grant toasts are not built.
**Result of the last test run (Team Lead, machine idle, after the layout fixes):** GUT 34 scripts, **476 tests: 475 pass, 0 fail, 1 pending** (the pending one is the audit for bug 015, the dropped-attempt toast text, a known defect left for M4), 21 434 asserts, 133 s. Python reference sim `test_rules.py` 117 OK; `validate_levels.py` 14 files, 0 failing. The only console noise is Godot's "resources still in use at exit" warning at shutdown. The layout fixes were checked on screenshots only (360×740 with notch and 375×667 at the largest text size), not yet re-run on the iOS Simulator or a real phone.

### 2026-12-05 — Session 6 (cont.): documentation cleanup (owner request)
The owner asked to check every md file for staleness and remove what we will not use. Three role agents (sonnet / medium) audited their own folders in parallel; the Team Lead did `CLAUDE.md`, `docs/TECHNICAL_PLAN.md`, `docs/PROGRESS.md` and `docs/tech/`.

| Area | Who | Result |
|---|---|---|
| `docs/ux/` | ux-ui-designer | `flows.md` 557 → ~300 lines, `screens.md` −264 lines: removed the old lives, language, account, purchase and Restart flows and screens (S02, S16, S18–S22); the tab bar is M4; `prototype/index.html` kept with a "partly superseded" banner; every file has a Status line |
| `docs/design/` | game-designer | Status line on every file; "Superseded by" notes in `decisions.md`; GDD album/FTUE/boss rows labelled M4; no numbers changed (prose already matched the JSON) |
| `docs/qa/` | qa-tester | `test-strategy.md` v0.2 with a BUILT / PLANNED / PARKED table; five files that will never exist were removed from the plan; language-switch tests removed; bugs 001 and 009–012 closed, 013/014/016/018 recorded as fixed; reports marked historical |
| `CLAUDE.md`, plan, progress, tech | Team Lead | M1–M3 marked done; planned folders (`art/`, `audio/`, `backend/`, `tests/`) labelled "not created yet"; M4 row said "430 levels", the launch scope is ~110; CI line corrected; the three backend docs carry a PARKED banner |

**Checked and kept:** no unreferenced scripts, no orphan files in `client/src` or `client/tests`; the 83 string keys not yet referenced are for the M4 map and album; the `extra.*` motion timings are for M5 polish. **Then, on the owner's word (same day):** the three parked backend docs (`api-contract.md`, `adr-001-backend-approach.md`, `data-and-privacy.md`, ~78 KB) were deleted; they stay in git history (`git show 29e1d99:docs/tech/<file>`). The owner chose to keep the HTML prototype (`docs/ux/prototype/index.html`, banner: partly superseded) as the only sketch of the M4 map and album. 0 broken links between md files.
