# M3 screens — Golden Khinkali, ads, settings, resume

**Status:** current (the truth for M3 screens; the HTML prototype was not rebuilt, see its banner).

Owner: `ux-ui-designer` · v1.0, 2026-12-05 · **The single M3 delta.** Where `screens.md` or `flows.md` disagrees with this file for S04 (top bar), S08, S09, S11, S12, S13 or S29, this file wins. Specs only; the clickable prototype is not rebuilt in this wave.

**Fixed by the owner:** Georgian only; 3 Golden Khinkali; −1 on **every** failed round, no free fails (Q35); +1 per 20 min with a visible `mm:ss` countdown, timer runs while the app is closed; quitting before the first move is free, after it counts as a fail (Q14b); rewarded ads only (+1 Khinkali when out, max 5 a day, Q36; +5 moves once per round on the fail screen); no coins, shop or purchases; board max 8 × 9; Settings has an assist switch (Q41, default assist ON). Assist never reads ads and ads never read assist (R-327).

**Design plan (frontend-design rule).** Palette and type are the existing greyscale tokens plus Noto Sans Georgian (painter owns colour later). Concept: *the Khinkali are the only "currency" the player ever sees, so they get one component, one shape language and one place*. Shape language: full = solid pleated dumpling, empty = dashed outline (never colour alone). Layout: left-aligned labels, buttons stacked full width, primary at the bottom in the thumb zone. Principles: (1) the cost of leaving is said in words before it happens; (2) an ad is always labelled, optional, and never the only way out; (3) waiting is shown honestly with a real countdown, never red, never pulsing. Check against the brief: no coin/price vocabulary survived, no timer on an offer, no guilt copy. Revised from the first draft: the fail screen first had two popups in sequence (offer, then result); merged into one popup with two states so the player never loses the board context or faces a stack.

---

## 1. Khinkali bar (component `KhinkaliBar`)

Three Golden Khinkali glyphs in a row plus an optional countdown. Placeholder art is named `PLACEHOLDER_khinkali_full`, `PLACEHOLDER_khinkali_empty` (32 × 32 pt source; painter replaces). Display only, not a button, except in the level-list variant where tapping it opens S12 if count is 0 and does nothing otherwise.

### Variants and sizes
| Variant | Glyph | Gap | Countdown | Used on |
|---|---|---|---|---|
| `full` | 32 pt | 8 | `ui.khinkali.next_in` caption under or beside the glyphs, `label` size, tabular digits | level list top bar, S12, fail popup state B, pause popup |
| `compact` | 20 pt | 4 | none (the count is in the accessibility label only) | game HUD top bar |

Bar height ≥ 48 pt (touch height where it is tappable). Never a fixed width: the countdown line wraps below the glyphs when the string is longer than the free width (Georgian runs ≈ 40 % longer).

### Placement
- **Level list (temporary dev list, replaced by the M4 map top bar)**: a 52 pt top bar (`mapTopBarHeight`) above the title: `KhinkaliBar full` left-aligned with its countdown on the same line, **gear 48 × 48** (Settings) right. Safe-area top inset applies. The bar stays pinned while the list scrolls.
- **Game HUD (S07)**: `compact` at the right end of the 64 pt top bar, after the score. At 360 pt wide the top bar is: pause 48 + moves counter ≥ 72 + score ≥ 72 + compact 76 = 268 plus gaps, fits. **Fallback if the developer finds it crowded: drop the compact bar from the HUD; the Khinkali are still shown in pause and fail popups.** The HUD bar never animates during a round (a Khinkali is only taken after the fail).
- **Popups** (`full`): at the top of the popup body, under the title.

### States
| State | What is shown | Cue not carried by colour |
|---|---|---|
| Full (3/3) | 3 solid glyphs; text `ui.khinkali.full` only in the `full` variant; no countdown | solid vs dashed |
| Partial (1–2) | solid glyphs left, dashed outline glyphs right, countdown `ui.khinkali.next_in` with `{time}` = `mm:ss` | dashed outline + text |
| Empty (0) | 3 dashed glyphs, countdown, and in S12 the title `ui.khinkali.empty.title` | dashed + text |
| Loading (clock not yet read at cold start) | glyphs from the last saved count, countdown shows `--:--` | text |
| Error (saved timestamps invalid / clock moved backwards) | keep the earliest safe value (economy.md); no message, no free Khinkali; countdown restarts from the safe value | none needed |
| Offline | identical. The timer uses the device clock; no network needed. No offline marker on the bar | none |
| Reduce motion | changes apply instantly: no fill animation, no wobble | none |

### The countdown reaches 0 while visible
1. The next glyph switches from dashed to solid (320 ms scale-in 0.9 → 1.0 with motion allowed; instant with reduce motion).
2. If the count is now below 3 the countdown restarts at `20:00` and goes on; if it is now 3 the countdown line is replaced by `ui.khinkali.full`.
3. On the **level list** and in **S12** a toast `ui.khinkali.new` appears once (3 s). **On the game HUD nothing animates and no toast** (the player is mid-round); the compact glyph just changes.
4. In S12 the popup turns into "play now" (see §3).
5. The display updates once per second from `now − saved timestamp`; it never counts down from a frozen number, so it is correct after backgrounding.

Accessibility: the bar exposes one label `ui.khinkali.count_label` (`{n}` of `{max}`) plus the countdown text; the countdown is not announced every second, only on focus.

---

## 2. Fail flow (S11 reworked) and pause captions

### Order of popups (the only sequence; one popup at a time)
```
moves = 0, goals unmet
  → S11 state A  "offer"  (only if the +5 ad is still unused this round AND an ad can be offered)
        ├─ watch ad (platform ad screen, not ours) ── reward ──> close popup, +5 moves, play on
        │                                           └─ closed early / failed ──> back to state A, message, button re-enabled
        └─ "no thanks" / close X / Android Back  ──> the fail is final: −1 Khinkali ──> S11 state B
  → S11 state B  "result"  (also shown directly, skipping A, when no ad can be offered)
        ├─ Retry, Khinkali ≥ 1 ──> new attempt (S07)
        ├─ Retry, Khinkali = 0 ──> S12 out of lives (replaces this popup)
        └─ Back to map / close X ──> level list
```
The Khinkali is taken **at the moment the player leaves state A without using the ad** (R-127), and it is shown to the player at that moment, in state B. Both states are the same popup frame; the content swaps in place (no second scrim, no stacking).

### State A "offer"
Top to bottom (popup ≤ 342 pt, padding 24, buttons full width, gap 12):
1. Close X (top right, 48 hit). It behaves exactly like "no thanks".
2. Title `ui.fail.title`.
3. `ui.fail.encourage`, then `ui.fail.points_short` (score levels) or `ui.fail.goals_left` + goal chips (goal levels).
4. One line `ui.fail.extra_moves_offer` (what the ad gives).
5. **Ad button (primary, 56 pt)**: `ui.ad.watch_moves` with the **ad badge** (`ui.ad.label`, ≥ 24 pt tall, 1 pt border, icon 16) inside the button, left of the label. Never a countdown, never a pulsing glow.
6. **"No thanks" (secondary)**: `ui.ad.no_thanks`. Equal width to the ad button. No guilt copy, no sad face.
The Khinkali bar is **not** shown in state A (nothing is lost yet; the bar appears in state B so the player sees the change).

State A sub-states:
| State | What is shown |
|---|---|
| Default | as above |
| Ad loading (tap pressed) | button shows spinner, label stays, width unchanged, other button stays enabled; 10 s timeout → failed |
| Ad failed to load or show | inline text `ui.ad.failed` under the button, button re-enabled; "no thanks" still works |
| Ad closed before the reward | inline text `ui.ad.not_finished`; button re-enabled, offer still unused |
| Offline / no ad ready | **state A is skipped**; popup opens in state B (no dashed disabled button, to avoid a dead end on every fail). The offer is not recorded as used |
| Success | popup closes, `ui.ad.moves_added` toast, moves counter +5 (instant with reduce motion), the 5 moves are playable at once, the offer is marked used (once per round). A second fail in the same round opens directly in state B |
| Reduce motion | popup swaps with a 100 ms crossfade, no shake, no falling tiles |

### State B "result"
1. Close X = Back to map.
2. Title `ui.fail.title`; `ui.fail.points_short` / goals-left as in A.
3. `KhinkaliBar full` with the **lost glyph animating from solid to dashed** (400 ms; instant with reduce motion), and the line `ui.fail.khinkali_lost` under it. Plain statement, no red, no exclamation.
4. If the count is now 0 also `ui.khinkali.empty.body`.
5. **Retry (primary, `ui.retry`)** and **Back to map (secondary, `ui.to_map`)**.
Retry at 0 Khinkali does not start a round: it opens S12. Retry never disappears or turns disabled (the player always has a visible next step).

| State (B) | |
|---|---|
| Default | as above |
| First-ever fail | adds one line `ui.fail.first` (existing S11 spec); one line, below the Khinkali line |
| Error (saving the Khinkali change failed) | toast `ui.error.save_retry`; the flow continues, the client retries the save; the bar shows the new count |
| Offline | identical |
| Reduce motion | instant bar change |

### App killed or backgrounded on the fail screen
Resume re-opens **state A** (the Khinkali is only taken when leaving it). If the ad was already used this round, state B.

### Pause popup (S08) captions
Pause popup order: title `ui.paused`, `KhinkaliBar full`, caption, buttons (Resume primary, Settings secondary, Leave level destructive-secondary). Retry stays out of the pause popup unless the developer needs it for testing (see questions).
- **Before the first move**: caption `ui.pause.quit_free`. **Leave level** acts at once, no confirm, no Khinkali change.
- **After the first move**: caption `ui.pause.quit_costs`. **A confirm dialog is needed** because the action spends a Khinkali and cannot be undone: S27 confirm, stacked on the pause popup (allowed exception to one-popup-at-a-time): title `ui.quit.confirm_title`, body `ui.pause.quit_costs`, buttons **`ui.quit_level`** (destructive: warning icon, double border, names the action) and **`ui.resume`** (the safe choice, primary position, so Back/X also means "stay"). After confirming: −1 Khinkali, level list, toast `ui.fail.khinkali_lost`.
- Android hardware Back in play = open the pause popup, never quit.

---

## 3. S12 Out of Khinkali

**Opened by**: Retry at 0; tapping a level at 0; tapping the Khinkali bar at 0 on the list. **Never blocks leaving**: Close X (48 hit, first frame) and a **Back to map** secondary button are always enabled; the list, album and settings stay reachable at 0 (economy.md).

Top to bottom: Close X · title `ui.khinkali.empty.title` · `KhinkaliBar full` (3 dashed) · countdown `ui.khinkali.next_in` (the same `mm:ss`, large label) · `ui.khinkali.empty.body` · **Ad button (primary 56 pt)** `ui.ad.watch_khinkali` with the ad badge · caption `ui.ad.left_today` (`{n}` left today) · **Back to map** (secondary).

| State | What is shown |
|---|---|
| Default | as above |
| Loading (clock) | countdown `--:--`, ad button enabled once the clock is read |
| Ad loading | spinner in the button, label stays, input blocked on that button only; 10 s timeout → failed |
| Ad failed | inline `ui.ad.failed`, button re-enabled |
| Ad closed early | inline `ui.ad.not_finished`, button re-enabled, the cap is **not** used |
| Offline | ad button **disabled** (dashed border, stays focusable) with `ui.offline.short` directly under it; countdown still runs |
| Daily cap reached (5/5) | the ad button and the `left_today` caption are **removed** (not greyed); in their place one plain line `ui.ad.daily_done`. Countdown, body and Back to map stay. No sad icon, no "come back tomorrow" pressure beyond that line |
| Success | glyph fills, toast `ui.ad.khinkali_added`, the popup turns into the "play now" state below. If the player came from Retry, the play button starts that same level |
| Countdown reaches 0 while open | glyph fills (instant with reduce motion); title and body are replaced by `ui.khinkali.new`; primary button becomes **Play now** (`ui.play`); the ad button and caption disappear |
| Count at 3 (cannot happen here) | the ad is never offered at max |
| Reduce motion | no fill animation, no countdown pulse |

No countdown on any offer, no "was/now", no urgency colour. The caption `ui.ad.left_today` is shown only while the cap is not reached; at 5/5 the daily-done line replaces it.

---

## 4. S13 Settings (M3)

**Opened from**: gear on the level-list top bar; **Settings** button in the pause popup. Full-height sheet with Back arrow top left (48 hit); from pause, Back returns to the pause popup (the round stays paused).

Grouped list, rows ≥ 56 pt, toggles 52 × 32 track with a 48 pt hit area and the text on/off (`ui.on` / `ui.off`) inside the track (state never colour only). Row = label left, toggle right, optional one-line description under the label (wraps, never truncated).

| Group | Row | Key |
|---|---|---|
| Sound | Sound effects toggle | `ui.settings.sound` |
| | Music toggle | `ui.settings.music` |
| | Haptics toggle | `ui.settings.haptics` |
| Accessibility | Reduce motion toggle (applies at once, including to this sheet) | `ui.settings.reduce_motion` |
| | Text size: Normal / Large / Extra large, segmented, live preview line (exists in strings; **optional**, the developer may defer it and hide the row) | `ui.settings.text_size` + 3 new option keys |
| Play | **Assist switch**, default ON | `ui.settings.assist` + `ui.settings.assist.desc` |

No language, account, restore-purchases, notification or about rows in M3.

### Assist switch wording (cultural lead picks the Georgian; EN meaning below)
Rules (R-329): never "easy", "casual", "help for weak players", "level", "difficulty"; never a warning or confirm dialog when turning it off; no change to stars, rewards or any lock. ON = the game may quietly help; OFF = pure designed rounds.

| Option | Label (EN meaning) | Description (EN meaning) | Note |
|---|---|---|---|
| **O1 (recommended)** | Helping hand | The game may lend a hand in a round. Turn it off to play every round exactly as it was made. | Positive noun, ON = help; matches "assist off" |
| O2 | Friendly rounds | Rounds may adapt a little to how you play. Off: every round is the same for everyone. | "Adapt" is honest; slightly more abstract |
| O3 | Rounds exactly as made (inverse: ON = no assist, default OFF) | Everyone plays the same board. | Inverted switch; clear, but conflicts with the owner's "assist off, default on" wording, so a second choice only |

The switch never mentions ads, Khinkali or stars. Turning it off takes effect from the **next attempt** (the running attempt keeps its frozen assist level); no dialog says so, the description is enough.

| State | |
|---|---|
| Default | as above, values from the save |
| Loading | n/a (local) |
| Error (save of a setting fails) | the toggle returns to its old position, toast `ui.error.save_retry` |
| Offline | identical |
| Reduce motion on | toggles switch instantly; sheet crossfades 100 ms |
| Large text | descriptions wrap, rows grow, the sheet scrolls; every toggle still ≥ 48 pt |

---

## 5. Resume after the app was killed

Trigger: cold start with an unfinished attempt in the save (moves ≥ 1, not won, not lost). The client replays the saved moves; **no Khinkali is lost** by a kill (the cost is only taken on a fail or a costly quit).

What the player sees:
1. Splash → **straight onto the board** (the level list is not shown first, to avoid a flash). Replay is shown as a finished board, not animated move by move.
2. One-line toast `ui.resume.toast` (`{n}` = round number), 3 s, bottom above the booster bar. Input is accepted at once; the idle hint timer restarts.
3. The compact Khinkali bar shows the count as it is **now** (including any Khinkali regenerated while the app was closed). No "+1 Khinkali" announcement for those; the list shows them in the normal way on the next visit.
4. Leaving works as usual (pause → leave, with the free/costs caption and the confirm for a costly quit).

| Case | What the player sees |
|---|---|
| Killed before the first move | not an unfinished attempt: starts on the list as usual |
| Killed on the fail screen | board then S11 **state A** again (ad unused) or state B (ad used); Khinkali not yet taken |
| Killed during the +5 ad | board with 0 moves left, S11 state A again; the ad offer is available if the reward was not recorded |
| Replay fails validation | list, toast `ui.error.generic`; the attempt is dropped **without** a Khinkali penalty |
| Khinkali regenerated while closed | no special UI; counts are simply current |
| Reduce motion | no fade-in of the board; toast instead of any banner |

---

## 6. String keys for the cultural lead

Reuse before inventing. `EN` is the reference meaning only. Placeholders in braces; Georgian never auto-uppercased; suffixes sit on nouns, not on placeholders. "Dev flagged" = added by the developer, notes say `needs native proofread`.

### Already exist (reuse, do not rewrite)
`ui.golden_khinkali`, `ui.khinkali.full`, `ui.khinkali.next_in` `{time}`, `ui.khinkali.empty.title`, `ui.khinkali.empty.body`, `ui.fail.title`, `ui.fail.encourage`, `ui.fail.points_short` `{n}`, `ui.fail.goals_left`, `ui.fail.khinkali_lost`, `ui.pause.quit_free`, `ui.pause.quit_costs`, `ui.retry`, `ui.to_map`, `ui.paused`, `ui.resume`, `ui.quit_level`, `ui.play`, `ui.close`, `ui.back`, `ui.on`, `ui.off`, `ui.loading`, `ui.settings.*` (sound, music, haptics, reduce_motion, text_size), `ui.offline.short`, `ui.error.generic`.
**Dev flagged, need native proofread:** `ui.khinkali.*`, `ui.fail.khinkali_lost`, `ui.pause.quit_free`, `ui.pause.quit_costs`, `ui.settings.haptics`, `ui.settings.reduce_motion`.
**UX asks to change:** `ui.settings.text_size` note says "if UX keeps it": keep, optional.

### New keys (none exist yet)
| Key | Screen | Purpose | EN meaning | Placeholders |
|---|---|---|---|---|
| `ui.ad.label` | all ad buttons | the badge that says it is an ad | Ad | |
| `ui.ad.watch_khinkali` | S12 | primary button | Watch an ad, get +1 Golden Khinkali | |
| `ui.ad.watch_moves` | S11 A | primary button | Watch an ad, get +5 moves | |
| `ui.ad.no_thanks` | S11 A | decline button, neutral | No thanks | |
| `ui.ad.left_today` | S12 | how many ad Khinkali remain today | Today you have {n} left | `{n}` |
| `ui.ad.daily_done` | S12 | cap reached, no guilt | Today's bonus Khinkali are used up. They come back tomorrow. | |
| `ui.ad.failed` | S11 A, S12 | ad did not load or show | The ad could not load right now. Try again in a moment. | |
| `ui.ad.not_finished` | S11 A, S12 | ad closed before the end | The ad was not watched to the end, so there is no bonus. | |
| `ui.ad.khinkali_added` | S12 toast | success | +1 Golden Khinkali | |
| `ui.ad.moves_added` | S07 toast | success | +5 moves | |
| `ui.fail.extra_moves_offer` | S11 A | what the ad gives | Want 5 more moves to finish this round? | |
| `ui.fail.first` | S11 B | first-ever fail, one reassuring line | Everyone misses sometimes. | (already in screens.md S11, not in the CSV) |
| `ui.khinkali.new` | list, S12 toast | countdown reached 0 | A new Golden Khinkali is ready! | |
| `ui.khinkali.count_label` | screen readers | bar accessibility label | Golden Khinkali: {n} of {max} | `{n}` `{max}` |
| `ui.quit.confirm_title` | S08 confirm | title of the costly-quit dialog | Leave the level? | |
| `ui.resume.toast` | S07 on cold start | unfinished level resumed | Continuing level {n} | `{n}` |
| `ui.error.save_retry` | any | a save failed, will retry | Could not save. We will try again. | (already in screens.md, not in the CSV) |
| `ui.settings.assist` | S13 | switch label (pick one of O1 to O3, §4) | Helping hand / Friendly rounds / Rounds exactly as made | |
| `ui.settings.assist.desc` | S13 | one-line description under the switch | see §4 table | |
| `ui.settings.text_size.normal` | S13 | segment option | Normal | |
| `ui.settings.text_size.large` | S13 | segment option | Large | |
| `ui.settings.text_size.xlarge` | S13 | segment option | Extra large | |

Not new (reuse): "Play now" is `ui.play`; "Back to map" is `ui.to_map`; "stay" in the quit confirm is `ui.resume`.

---

## 7. Developer handoff

Tokens are in `client/data/ux/tokens.json` (added in this wave under `components`: `khinkaliBar`, `adBadge`, `adButton`, `settingsRow`, `confirmDialog`, `resumeToast`). Read through `UiTokens` as usual; add `PATHS` entries as needed. Every number below is a token; no scene hardcodes.

| Component | Node / control suggestion | Tokens |
|---|---|---|
| `KhinkaliBar` | `HBoxContainer` of 3 `TextureRect` (PLACEHOLDER_khinkali_full / _empty) + a `Label` for the countdown; script drives a 1 s `Timer` from the saved timestamps (never a decrementing counter) | `components.khinkaliBar.glyphSize`, `glyphSizeCompact`, `glyphGap`, `glyphGapCompact`, `minHeight`, `fillMs`, `lostMs`; `typography.scale.label` |
| Level-list top bar | `HBoxContainer` (height `mapTopBarHeight`): `KhinkaliBar` left, expand spacer, gear `Button` right | `components.mapTopBarHeight`, `components.iconButton.hit`, `layout.screenMarginX` |
| HUD compact bar | `KhinkaliBar` (compact) as the last child of the top bar | `components.khinkaliBar.glyphSizeCompact` |
| Ad button | `Button` (primary, large) with an `AdBadge` child (`PanelContainer` + icon + `Label`), spinner state, 10 s timeout | `components.button.large`, `components.adBadge.minHeight`, `iconSize`, `components.adButton.loadingTimeoutMs` |
| Fail popup (A/B) | existing `_popup("lose", ...)` frame; swap the content `VBoxContainer` children in place | `components.popup.*`, `layout.popupMaxWidth` |
| Quit confirm | second popup frame above the pause popup, `popup` layer + 1 | `components.confirmDialog.*`, `layers.popup` |
| Settings row | `HBoxContainer` row: label (autowrap) + `CheckButton`/custom toggle; description `Label` under | `components.settingsRow.minHeight`, `components.toggle.*`, `typography.scale.caption` |
| Resume toast | existing `show_toast` | `components.toast.durationMs` |
| Daily-cap and offline lines | plain `Label`, `colorTextSecondary` | `typography.scale.caption` |

Behaviour notes for the developer: (1) the Khinkali count shown is always computed from timestamps, never stored as a ticking value; (2) the fail charge happens when the player leaves state A without the reward, and the charge must be saved before state B is drawn; (3) the ad offer and the daily counter are stored per round and per day; (4) assist is read only from the setting and `fail_streak`, never from ad state.

## 8. Questions

- **Owner:** the extra tap on every fail (state A, then B) is the price of showing the Khinkali change clearly. Alternative: a single popup with Retry and Back below the ad button, charge shown as a toast. Recommendation: keep two states in one popup; the cost line must be read before it happens.
- **Owner / developer:** the existing pause popup has **Retry**; the v1 override removed Restart. If it stays for tests, Retry after the first move must use the same confirm and the same fail charge as Leave.
- **Cultural lead:** choose the assist label (O1–O3) and the Georgian for all new keys in §6.
- **Game designer:** the daily cap 5 and the 20 min regeneration should be in `economy.json` so the UI reads them; confirm whether the cap resets at local midnight.
