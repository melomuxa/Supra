# Screen inventory — v1 (M1 update)

2026-12-05: S04/S11/S12/S13 stale lists replaced by pointers to m3-screens.md

**v1 changelog (2026-12-03):** Georgian only (S02 removed); no currency, shop or purchases (S18-S20 removed; S16/S17 wardrobe removed; S21/S22 account and cloud save parked); S14 is now the Album (M4); lives are 3 Golden Khinkali (S12, M3); new S29 extra-moves ad offer; S07 board is 8 × 9 with score/target instead of stars; S11 has no paid continue; boosters are Chokha Whip and Mountain Wind. Phase tags P1-P4 are superseded by M1-M5 (see `flows.md` changelog). Where a section below disagrees, its **v1 override** wins. **M3 (2026-12-05): `m3-screens.md` is the single delta for S04 top bar, S08, S09, S11, S12, S13 and S29; it wins over everything below for those screens.** Added M1 screen: **Dev level list** (developer-only list of test levels).

Owner: ux-ui-designer. Companion to `flows.md` (how screens connect) and `ui-kit.md` / `tokens.json` (measurements). All visible text is a placeholder key `[ui.*]`; final copy and ka/en strings come from `cultural-lead`. Reference frame 390×844 pt; also checked at 360×740 and 768×1024 (see `ui-kit.md`).

## Conventions

- **Phase**: P1 = in the P1 prototype build; P2 / P3 / P4 = later.
- **States** listed for every screen. Where a standard state does not apply it says `n/a` and why, so a missing state is a bug, not an omission.
- Standard state vocabulary: *Default · Loading · Empty · Error · Offline · First-time · Reward · Purchase pending / failed · Text-expanded · Large text · Reduce motion*.
- Three cross-cutting states apply to every screen and are not repeated in each table:
  - **Text-expanded**: every label may be up to 40 % longer (ka) and wrap to 2 lines; containers grow, nothing is clipped or fixed-width.
  - **Large text** (Text size = Large / Extra large, ×1.25 / ×1.5): content scrolls; HUD numerals cap at ×1.3.
  - **Reduce motion**: no pulsing, parallax, shake or particle bursts; transitions become a 100 ms crossfade; counters change instantly.
- Safe areas: bars sit inside the safe area, backgrounds bleed under it. Back = system Back / back-swipe (see `flows.md` global rules).

## Screen index

| ID | Screen | Phase | Type |
|---|---|---|---|
| S01 | Splash / boot | P1 | Full screen |
| S02 | ~~Language picker~~ | removed (Georgian only) | — |
| S03 | Tutorial coach-mark overlay | P1 | Overlay on S07 / S04 |
| S04 | Region map (journey) | M4 (dev list in M1) | Main tab |
| S04b | Georgia overview | P3 (optional) | Full screen |
| S05 | Region complete and region intro | P2 | Full screen |
| S06 | Level start popup | P1 | Popup |
| S07 | Gameplay HUD | **M1** (score/target, moves, pause); M2 chips + boosters | Full screen |
| S08 | Pause menu | **M1** | Popup |
| S09 | Resume interrupted level | P2 | Dialog |
| S10 | Win | **M1** | Full screen |
| S11 | Fail (out of moves) | **M1** | Full screen |
| S12 | Out of Golden Khinkali (rewarded ad +1) | M3 / M5 | Popup |
| S13 | Settings | **M1** | Full screen |
| S14 | Album (page per region) | M4 | Main tab |
| S15 | Album item detail | M4 | Sheet |
| S16 | ~~Wardrobe / dress-up~~ | removed | — |
| S17 | ~~Garment info~~ | merged into S15 | — |
| S18 | ~~Shop and buy sheet~~ | removed | — |
| S19 | ~~Purchase confirm~~ | removed | — |
| S20 | ~~Purchase result~~ | removed | — |
| S21 | ~~Account~~ | parked | — |
| S22 | ~~Cloud-save conflict~~ | parked | — |
| S23 | About, credits, licences | P1 | Full screen |
| S24 | Consent and privacy | P4 | Full screen / dialog |
| S25 | System states: offline indicator, toast, error dialog, recovery, force update | P1 / P2 / P4 | Components + screens |
| S26 | Reward reveal | P2 / P3 | Sheet |
| S27 | Generic confirm dialog | P1 | Dialog |
| S28 | Region gate sheet | M4 | Bottom sheet |
| S29 | Extra moves offer (rewarded ad, once per round) | M3 UX / M5 real ads | State A of S11 (`m3-screens.md` §2), not a separate popup |
| DEV | Dev level list | **M1** | Full screen |

---

## S01 Splash / boot — P1

**Purpose**: cover engine start and save load; show the studio / game mark.
**Elements**: logo placeholder `[ui.app_name]`; no text beyond that; optional thin progress bar (only after 1.5 s).
**Entry**: app launch. **Exit**: first launch → S02; returning → S04 (or S09 / S25-REC).
**States**
- Default: logo, ≤ 1.5 s on a warm start.
- Loading: after 1.5 s a progress bar and `[ui.loading]` appear. Never a spinner without text.
- Empty: n/a.
- Error: save unreadable → S25-REC (recovery). Asset pack missing / engine error → full-screen `[ui.error.boot]` with **Try again**.
- Offline: n/a (boot is offline-first).
- First-time: next screen is S02.
- Reduce motion: static logo, no animated intro.

## S02 Language picker — P1

> **v1 override:** REMOVED in v1. The game is Georgian only; first launch goes splash → tutorial.

**Purpose**: choose ka or en once, at first launch.
**Elements**: title `[ui.language.title]`; two large option buttons (≥ 56 pt tall, full width) labelled with the endonyms `[lang.ka.endonym]` / `[lang.en.endonym]`; device-locale option pre-selected, marked with a check icon and `[ui.selected]` text; **Continue** button (primary, bottom).
**Entry**: first launch only. **Exit**: Continue → tutorial level 1 (S07).
**States**
- Default: device locale pre-selected.
- Loading / Empty / Error / Offline: n/a.
- First-time: this is the first-time screen.
- Text-expanded: option buttons grow in height, never in a fixed width.
- Switching language re-renders this screen immediately so the player sees the result before continuing.

## S03 Tutorial coach-mark overlay — P1

**Purpose**: teach by doing; one instruction at a time on top of the real board.
**Elements**: dimmed layer with a cut-out around the target; a speech card `[ui.tutorial.step_n]` placed away from the target; a pointing hand/arrow icon; **Skip** (text button, top right, ≥ 44 pt hit area). Input outside the cut-out is blocked, except Skip and Pause.
**Entry**: tutorial level 1; first appearance of each new mechanic (`hints_seen`). **Exit**: step completed → next step or overlay dismissed; Skip → marks hints seen.
**States**
- Default: one step.
- Loading / Empty / Offline: n/a.
- Error: a target that is not on screen (layout bug or text size) → overlay is dismissed and the hint is marked unseen to retry next time.
- First-time: the only context it appears in.
- Reduce motion: hand icon is static with a ring outline instead of a moving swipe animation.
- Large text: the card grows and scrolls if it would cover the target; the target is never covered.

## S04 Region map (journey) — P1

**Purpose**: show progress, choose the next level, reach Album and Settings.
**Elements**
- Top bar (52 pt): Golden Khinkali bar with `mm:ss` countdown and gear → S13. Placement and states: `m3-screens.md` §1. No currency pill.
- Scrolling vertical path, start at the bottom. Region header bands (name key + small ornament slot). Level nodes: number inside, stars below (shape + count), states locked / unlocked / current / completed (each differs by icon or shape, not colour alone: padlock icon, filled disc, ringed double-size disc, check mark).
- Region gate node at each region end (progress text + bar) → S28.
- "Coming soon" band after the last built region (`[ui.map.coming_soon]`).
- "Jump to current level" button (48 pt, bottom right, above the tab bar) when the current node is off-screen.
- Tab bar (64 pt + inset): Map · Album, with numeric badges.
**Entry**: launch, win/fail exits, tab bar. **Exit**: node → S06 (or S12 if 0 lives); gate → S28; tabs; gear → S13.
**States**
- Default: map centred on the current node.
- Loading: path outline with grey placeholder nodes; top bar shows last known values; no spinner.
- Empty: n/a (level 1 always exists). New player: only the first node is unlocked.
- Error: region art failed to load → flat background, nodes and path still work; a toast `[ui.error.art]` once.
- Offline: cloud-off icon + `[ui.offline.short]` in the top bar; everything else works.
- First-time: after the tutorial the next node is highlighted and a coach mark (S03) says tap it.
- Reward: after a win the node animates its new stars; a newly unlocked region shows a one-time "new" mark on its header (text + icon).
- Reduce motion: no pulsing node, no animated scroll; map jumps to the target.
- Tablet: map path stays in the 430 pt column, scenery fills the sides.

## S04b Georgia overview — P3 (optional)

**Purpose**: an atlas of Georgia showing regions visited and to come.
**Elements**: stylised map, region markers with completion rings (text `n/m`), tap a region → scrolls S04 to it. Close X.
**Rule**: drawn within Georgia's internationally recognised borders (project rule 8). Anything touching borders goes to the owner before art starts.
**States**: Default · Loading (silhouette) · Offline n/a · Reduce motion (no marker animation).

## S05 Region complete and region intro — P2

**Purpose**: celebrate finishing a region, then introduce the next one.
**Elements**: *Complete*: region name, recipes `x/y`, garments `y/z` (text and icons), **Continue**, Close X. *Intro card*: next region name (ka and en), one intro line `[content.region.<id>.intro]`, one dish and one garment illustration, **Start journey** button.
**Entry**: win on a region's last level (after S10). **Exit**: Continue → travel transition → S04 in the new region.
**States**: Default · Loading n/a · Empty: region with 0 collectibles shows only the completion line · Error n/a · Offline n/a · Reward: collectibles counted up (instant with reduce motion) · Next region not built → card is replaced by `[ui.map.coming_soon]` and the button returns to the Map.

## S06 Level start popup — P1

**Purpose**: show what the level asks and start it.
**Elements**: Close X (top right, 44 pt); title `[ui.level] N`; goal list (each goal = shape icon + number + short key; up to 4); moves count (`[ui.moves]` + numeral); (no pre-level boosters, no purchases) **Play** (primary, 56 pt, bottom); (P2) lives pill reminder.
**Entry**: tap node, **Next level** on S10. **Exit**: Play → S07; Close / Back → S04.
**States**
- Default.
- Loading: n/a (level data is local).
- Empty: n/a. Error: level data missing/invalid → dialog `[ui.error.level]` with **Back**; reported by the client as a bug.
- Offline: n/a.
- First-time (a new goal type or mechanic): a one-line explanation row `[ui.level.goal_explainer.<type>]` appears under the goal.
- Out of lives (P2): replaced by S12.
- Hard level (P2, optional): a text-only tag `[ui.level.hard]` with an icon; no colour-only cue.
- Reduce motion: popup fades in 100 ms.

## S07 Gameplay HUD — P1

**Purpose**: the match-3 board and everything needed to play it with one hand.
**Layout** (reference 390×844, details in `ui-kit.md`):
- Top bar (64 pt, read-only): level label `ui.level` (left), **moves counter** (centre, 32 pt numerals), **score/target** (right, `ui.hud.score` over `score/target`, no wrap). No stars. (M1)
- Goal strip (72 pt, M2): up to 4 goal chips = shape icon (32) + remaining count; a completed goal swaps its number for a check icon.
- Board: up to **8 columns × 9 rows** (owner cap), 12 pt side margins; tile pitch ≈ 44.8 pt at 390 wide (12 pt margins + 4 pt padding) and ≈ 41 pt at 360 wide, **below the 44 pt target**: accepted because a swipe needs only the tile to be grabbed, tap-tap is the alternative, and tiles touch with no gaps. Boards with fewer columns use a larger pitch. Check: 9 rows × 41 = 369 pt tall fits between HUD and bottom bar at 360×740 (≈ 380 pt free). Centred, centred in the space between the goal strip and the bottom bar. Extra vertical space on tall phones is scenery, not extra UI.
- Bottom bar (96 pt + inset, thumb zone): **Pause** (48 pt, left) and **two booster slots**: Chokha Whip and Mountain Wind (64 pt each, count badge, M2). A slot with 0 is disabled (dashed, count 0), never a "+".
**Entry**: S06 Play, Try again, tutorial. **Exit**: win → S10; fail → S11; Pause → S08; (P2) system interruption → S08.
**States**
- Default: idle board, input accepted.
- Loading: level building ≤ 300 ms, board appears fully formed; if slower, board area shows a plain placeholder; no spinner over the HUD.
- Selected tile: tile enlarges 1.08× and gets a 4 pt outline (thickness, not colour, is the cue); a second tap on a neighbour swaps; drag also swaps.
- Invalid swap: tiles slide out and back, plus a short buzz haptic (reduce motion: a 2 pt outline flash, no slide).
- Resolving cascade: input locked, moves counter already decremented.
- Low moves (≤ 5): the counter gets a heavy border and a `!` icon; with motion allowed it also pulses once per move, never continuously.
- Goal completed: chip shows a check; if all goals are complete before moves end, remaining moves convert to bonuses (game-designer rule).
- Booster target mode: banner `[ui.booster.pick_target]` with **Cancel**, the selected slot has a thick outline, the board dims slightly. Untargetable tiles get a crossed-out outline (shape cue).
- Empty booster slot: disabled, toast that none are left; no purchase path. Mountain Wind shuffles at once; Chokha Whip enters target mode. Neither costs a move.
- Shuffle needed (no valid moves): banner `[ui.board.shuffling]` for the shuffle duration; the board reshuffles automatically.
- Error: none expected; a logic error opens S25 error dialog with **Back to map** and logs a report.
- Offline: n/a. First-time: coach marks (S03). 
- Reduce motion: swaps and falls at 0.5× duration without overshoot; no shake; no combo screen flash; particle bursts replaced by a single static highlight.
- Small phone (360×740): pitch ≈ 41, board ≈ 330×375; everything still fits without scrolling.

## S08 Pause menu — P1

> **M3: full spec in `m3-screens.md` §2** (popup order, Khinkali bar, captions, costly-quit confirm). The old element list (Restart, Quit to map) is removed.

**Purpose**: stop, adjust, or leave.
**Elements**: see `m3-screens.md` §2. Close X = Resume · title `[ui.paused]` · Khinkali bar (full) · **Resume** (primary) · **Settings** (→ S13, Back returns here) · **Leave level** (`[ui.quit_level]`) with caption `[ui.pause.quit_free]` before the first move or `[ui.pause.quit_costs]` after it. No Restart.
**Entry**: Pause button, Back, app returned from background. **Exit**: Resume → S07; Leave → S04 (after the S27 confirm when the quit costs a Khinkali).
**States**: Default · Loading/Empty/Offline n/a · Error n/a · First-time: none · Large text: buttons stack and the popup scrolls.

## S09 Resume interrupted level — P2

> **M3: REPLACED by `m3-screens.md` §5.** No dialog: the board opens directly with a one-line toast `[ui.resume.toast]`. Corrupt replay: back to the list with `[ui.error.generic]`, no Khinkali penalty. Full table in §5.

## S10 Win — P1

**Purpose**: reward the player and offer the next step.
**Elements**: title `[ui.win.title]`; stars (3 shapes, filled or outlined) with text `[ui.stars] n/3`; (P2+) reward rows: booster, album item; (replay) `[ui.win.no_new_rewards]`; buttons bottom: **Next level** (primary), **Map** (secondary), **Replay** (tertiary, only if stars < 3).
**Entry**: S07 goals complete. **Exit**: Next → S06; Map → S04; Replay → S07; collectible → S26 first; last region level → S05.
**States**
- Default: stars + buttons.
- Loading: n/a. Empty: no rewards (replay) → text line instead of rows.
- Error: reward grant fails to save → toast `[ui.error.save_retry]`, rewards are queued and retried; the screen still proceeds.
- Offline: n/a (rewards are local; cloud sync later).
- First-time (first win ever): extra line `[ui.win.first]`.
- Reward: rows appear one by one; tap skips; reduce motion shows all at once.
- Reduce motion: no confetti; static star burst shape.

## S11 Fail (out of moves) — P1

> **M3: full spec in `m3-screens.md` §2.** One popup with two states: **A "offer"** (rewarded +5 moves ad, once per round; skipped when no ad is available) and **B "result"** (Khinkali −1 shown, Retry, Back to map). No paid continue, no coins, no Restart. Retry at 0 Khinkali opens S12.

**Purpose**: explain the loss kindly and offer a fast retry.
**Elements**: see `m3-screens.md` §2 (state A and state B tables). Close X = Back to map in state B, and "no thanks" in state A.
**Entry**: S07 moves 0 with goals unmet. **Exit**: Retry → S07 (or S12 at 0 Khinkali); +5 moves ad → S07 continues; Back to map / X → S04.
**States**: Default · Ad loading / failed / closed early / Offline (state A skipped) / Error (Khinkali save retried): see `m3-screens.md` §2 · First-time: one line `[ui.fail.first]` in state B · Reduce motion: instant bar change, 100 ms crossfade between states.

## S12 Out of lives (out of Khinkali) — P2

> **M3: full spec in `m3-screens.md` §3** (countdown, rewarded ad for +1 Golden Khinkali, daily cap 5, offline and cap states, Play now at countdown 0). The old heart row `0/5`, coin refill and paid-ad rows are removed.

**Purpose**: explain the wait honestly and give choices.
**Elements**: see `m3-screens.md` §3. Close X · title `[ui.khinkali.empty.title]` · three dashed Khinkali · `[ui.khinkali.next_in]` countdown · rewarded ad button labelled as an ad · **Back to map**. No coins, no shop, no timer on any offer.
**Entry**: tap a level at 0 Khinkali; Retry at 0; tap the Khinkali bar at 0. **Exit**: Back to map / Close → S04; countdown at 0 → **Play now**; ad success from Retry → that level.
**States**: see `m3-screens.md` §3 table (Default, Loading `--:--`, Ad loading / failed / closed early, Offline, Daily cap reached, Reduce motion).

## S13 Settings — P1

> **M3: full spec in `m3-screens.md` §4.** M3 rows: Sound (effects, music, haptics), Accessibility (reduce motion, optional text size), Play (assist switch, default ON). The old language, account, purchases and about rows are not in M3.

**Purpose**: sound, accessibility and the assist switch.
**Elements**: see `m3-screens.md` §4 (grouped list, rows ≥ 56 pt, toggles show `[ui.on]` / `[ui.off]` in the track).
**Entry**: Map gear, Pause. **Exit**: Back to caller.
**States**: see `m3-screens.md` §4 table (Default, Error on save with `[ui.error.save_retry]` and the toggle reverting, Offline identical, Reduce motion, Large text). Language change does not exist (Georgian only).

## S14 Collection hub — P3 (placeholder in P1 prototype)

> **v1 override:** **Album**, M4. A pager of region pages (3 launch regions), each with Dishes (3) and Attire (3) cards; locked = dashed silhouette + lock icon + text. No Wardrobe tab. Empty state `ui.album.empty`.

**Purpose**: browse recipes and garments; entry to dress-up.
**Elements**: title; two sub-tabs **Recipes · Wardrobe** (segmented, ≥ 48 pt); *Recipes*: sections per region with card grids (3 per row at 390 pt, 2 at 360 when text is large); each card: art or silhouette, name or `?`, "New" label; progress `n/m` per region and overall; tab-bar badge for new items.
**Entry**: tab bar, S26 "View in collection". **Exit**: card → S15; Wardrobe → S16.
**States**
- Default.
- Loading: card skeletons with silhouettes.
- Empty: all silhouettes, text `[ui.collection.empty]`, **Play** button → S04.
- Error: art missing → generic placeholder card with the name still shown.
- Offline: n/a.
- First-time: coach mark pointing at the first new item.
- Reward: new item card scales in once, then stays with "New" until opened.
- Text-expanded: names wrap to 2–3 lines; the card grows in height.

## S15 Recipe detail — P3

**Purpose**: tell the story of a dish.
**Elements**: Back/Close X; art (large); name ka + en; region chip; story text `[content.recipe.<id>.story]` (scrolls); ingredients list `[content.recipe.<id>.ingredients]`; "Earned in level N" line; UNVERIFIED marker visible in dev builds only for unreviewed content.
**States**: Default · Loading (art skeleton) · Empty: story missing → hides that block, not an empty box · Error n/a · Offline n/a · Locked (opened from a locked card): silhouette + `[ui.collection.locked_hint]` + **Go to level** button · Large text: text scrolls; art shrinks to keep the title visible.

## S16 Wardrobe / dress-up — P3 (placeholder in P1 prototype)

> **v1 override:** REMOVED in v1 (no dress-up).

**Purpose**: dress the traveller in collected regional garments.
**Elements**: character preview (≥ 40 % of height, top); slot tabs (placeholder: Head · Body · Belt · Accessory); garment grid (thumb zone); Reset; set-progress chips per region (`3/5`); Back.
**Entry**: S14 → Wardrobe. **Exit**: Back → S14; info → S17.
**States**: Default · Loading: preview silhouette + grid skeletons · Empty: no garments yet → default outfit shown, grid shows locked silhouettes with hints · Error: garment art fails → name-only tile; equip still works · Offline n/a · First-time: coach mark on the first owned garment · Reward: newly owned garment is marked "New" · Reduce motion: no idle animation, equip is an instant swap.

## S17 Garment info / detail — P3

> **v1 override:** v1: merged into S15 (album item detail: art, name, short fact, UNVERIFIED flag until cultural review).

**Purpose**: explain a garment and how to unlock or wear it.
**Elements**: Close X; art; name ka + en; region; cultural note (UNVERIFIED until reviewed); owned → **Wear** / **Remove**; locked → unlock hint and **Go to level**.
**States**: Default · Locked · Owned · Worn · Error n/a · Large text: scrolls.

## S18 Shop (and compact buy sheet S18c) — P3 / P4

> **v1 override:** REMOVED in v1 (no shop, no purchases).

**Purpose**: spend coins on boosters and lives (P3); buy coin packs and bundles with real money (P4).
**Elements**: top bar (coins balance, Back when entered from another flow); sections *Boosters*, *Lives*, (P4) *Coin packs*, *Bundles*; product card = art, name, quantity, price button showing the price (coins or store-formatted real money); footer **Restore purchases**; every offer card has an info/close affordance where it appears as a popup. No countdown timers, no crossed-out fake prices.
**S18c** (compact sheet from an empty booster slot): item, quantity, price, **Buy**, Close X, shortfall + **Go to shop**.
**Entry**: tab bar, coins pill, F05/F06/F07. **Exit**: tab/back; Buy → S19.
**States**
- Default.
- Loading: product cards as skeletons; price buttons show `...` only for ≤ 2 s, then fall back to the cached catalogue.
- Empty: catalogue unavailable and no cache → text `[ui.shop.unavailable]` + **Try again**; never a blank screen.
- Error: store unavailable → inline banner + **Try again**.
- Offline: cached catalogue dimmed, Buy disabled, banner `[ui.offline.shop]`.
- First-time: none; no offer pops up.
- Purchase pending: card shows "pending" (icon + text), banner S20. Purchase failed: dialog S20.
- Reward: S26.

## S19 Purchase confirm — P3

> **v1 override:** REMOVED in v1.

**Purpose**: last check before spending.
**Elements**: Close X; item art + name; quantity; **price** (large, real); (soft currency) balance before → after; **Buy** (primary, price repeated on the button) and **Cancel**.
**States**: Default · Loading (button shows spinner + label stays, disabled) · Error → S20 · Insufficient coins: **Buy** replaced by **Go to shop** with shortfall text · Offline: Buy disabled with reason.

## S20 Purchase result: pending and failed — P3 / P4

> **v1 override:** REMOVED in v1.

- **Pending banner**: persistent inline banner `[ui.purchase.pending]`, non-blocking, dismissible, reappears on S18 until resolved.
- **Failed dialog**: title, plain reason, "You have not been charged" or "Check with the store" as applicable, **Try again** and **Close**. Store error adds **Contact support**.
- **Success**: S26.
- **Cancelled**: no dialog.

## S21 Account — P2

> **v1 override:** PARKED in v1 (backend parked).

**Purpose**: link, view and unlink an account.
**Elements**: status header (linked provider and masked identifier, or `[ui.account.not_linked]` with the benefit line `[ui.account.benefit]`); **Link with Apple** (iOS, listed first when other providers exist) / **Link with Google** / other per backend ADR; **Sign out**; (P4) **Delete account** (destructive).
**States**: Default · Loading: provider buttons disabled with spinner during auth · Offline: buttons disabled with reason · Error: auth failure dialog with Try again · Linked: shows the last sync time (text) · Conflict → S22 · First-time: n/a.

## S22 Cloud-save conflict — P2

> **v1 override:** PARKED in v1.

**Purpose**: let the player decide between two different saves.
**Elements**: title `[ui.conflict.title]`; two equal cards *This device* / *Cloud* with region, level, stars, collection count, last played; the card with more progress gets the text label `[ui.conflict.more_progress]`; nothing pre-selected; **Use this device** / **Use cloud** (each repeats which one will be replaced); **Decide later** (close X). A line explains the other save is kept as a backup.
**States**: Default · Error: upload/download fails → dialog with Try again; local data untouched · Offline n/a (conflict needs network) · Large text: cards stack vertically.

## S23 About, credits, licences — P1

**Purpose**: version, credits, legal.
**Elements**: app name + version + build; credits list; **Open-source licences** (scrolling text including the SIL OFL 1.1 text and copyright lines for each embedded font); Terms link; Privacy link (opens the system browser).
**States**: Default · Offline: links open the browser's own offline error; no special handling · other n/a.

## S24 Consent and privacy — P4

**Purpose**: consent for analytics, personalised ads and tracking, only where applicable.
**Elements**: explanatory text; **Accept** and **Decline** with equal size, weight and prominence; **Manage** (granular options); links to Privacy policy.
**States**: Default · First-time (shown after first win) · Settings re-entry (current choices pre-filled) · Offline: still works, choices are stored locally and synced later.

## S25 System states — P1 / P2 / P4

- **S25-OFF Offline indicator**: top-bar cloud-off icon + `[ui.offline.short]`. Non-blocking.
- **S25-TOAST Toast**: bottom, above the tab bar (or above the bottom bar on S07), ≥ 48 pt, 3 s, one line + optional action. Never the sole carrier of required info.
- **S25-ERR Error dialog**: icon + title + one-sentence explanation + (collapsible) code line + **Try again** / **Close**.
- **S25-REC Recovery** (P1): corrupt save → options **Restore from cloud** (if linked), **Restore from backup**, **Start over** (confirm). Explains what each does and its cost.
- **S25-FU Force update / maintenance** (P4): full-screen, one **Update** button (or **Try again** for maintenance); only for unsupported builds.

## S26 Reward reveal — P2 / P3

**Purpose**: celebrate an item the player just earned or bought (collectible, coins, booster).
**Elements**: item art large; name; short line; **View in collection** (for collectibles) and **Continue**; Close X. Multiple rewards queue; a "2 of 3" text indicator with a **Skip all** button.
**States**: Default · Reduce motion: no burst, instant reveal · Large text: wraps · Error n/a (rewards are already granted).

## S27 Generic confirm dialog — P1

**Purpose**: confirm destructive or costly actions (Restart, Quit, Delete, Start over).
**Elements**: title; one sentence saying exactly what happens and the cost; **Confirm** (labelled with the action, e.g. `[ui.quit_level]`, never just OK) and **Cancel**. Destructive confirms use the destructive button style: heavier border + icon, not red alone.
**States**: Default · Large text: buttons stack.

## S28 Region gate sheet — P2

> **v1 override:** M4, shown on the map. Same layout.

**Purpose**: explain what is needed to open the next region.
**Elements**: Close X; region name; requirement text and progress bar (`34/45`); **Go to level X**; locked art preview of the next region (silhouette).
**States**: Default · Requirement met (becomes **Continue**, shown on the Map instead) · Next region not built → `[ui.map.coming_soon]`.

---

## Shared components (specs in `ui-kit.md`)

| Component | Used on | Notes |
|---|---|---|
| Top bar (map) | S04 | Khinkali bar, gear; 52 pt |
| Top bar (HUD) | S07 | read-only; 64 pt |
| Tab bar | S04, S14, S18 | Map · Album; 64 pt + inset; numeric badges |
| Popup / dialog | S06, S08, S09, S12, S22, S27 | centred, ≤ 342 pt wide, Close X, scrolls if tall |
| Bottom sheet | S17, S18c, S19, S28 | anchored bottom, grab handle is decorative, Close X present |
| Toast / banner | everywhere | S25 |
| Buttons | everywhere | primary, secondary, tertiary, destructive, purchase, icon, close |
| Goal chip | S06, S07, S11 | shape icon + number |
| Booster slot | S06 (P3), S07 | icon + count badge, plus when empty |
| Level node | S04 | locked, unlocked, current, completed |
| Star row | S04, S10 | shapes plus text `n/3` |


---
## S29 Extra moves offer (new in v1, M5 ads)

> **M3 change:** S29 is merged into S11 as state A, in one popup frame with state B. **Full spec: `m3-screens.md` §2.** The offer is skipped (state B directly) when the ad is unavailable or offline, not shown as a disabled button.

**Purpose**: when moves run out, offer +5 moves for watching a rewarded ad, once per round.
**Layout**: see `m3-screens.md` §2 (state A). Title `ui.fail.title`, line `ui.fail.points_short`, primary "watch an ad, +5 moves" (labelled as an ad), "no thanks" (decline), close X (same as decline).
**States**: see `m3-screens.md` §2 (default, ad loading, ad failed or closed early, success, reduce motion).
**Rules**: once per round; never shown on a win; no timer; the offer does not change level difficulty.

## Keys requested from cultural-lead (missing in strings.csv, shown as `[key]` in the prototype)
`ui.ad.watch_moves`, `ui.ad.watch_khinkali`, `ui.ad.label`, `ui.ad.no_thanks`, `ui.ad.moves_added`, `ui.ad.khinkali_added`, `ui.replay`, `ui.restart.*` (dropped), `booster.none_left`, `ui.region.progress`, `ui.gate.*` (M4), `ui.settings.tile_symbols`, `ui.settings.reduce_motion.hint`, `ui.about.*`, `ui.text.normal/large`, `content.*` (album facts, M4).
