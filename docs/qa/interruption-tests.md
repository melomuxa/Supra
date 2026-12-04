# Interruption and edge-case tests — mobile Match-3

Owner: `qa-tester` · v0.1 draft, 2026-12-03 · Companion to `test-strategy.md` (L7/L8) and `device-matrix.md`.

**Expected results are proposals.** They state the behaviour QA will hold the game to unless `game-designer` / `game-developer` / `ux-ui-designer` decide otherwise; where a design decision is needed it is marked **(design)**. Cases about lives, timers and daily rewards apply only if the economy contains them (open question 5 in the strategy).

**Invariants that hold for every case** (a case fails if any is violated, even if its own "Expected" passes):
- **I-1** No crash, hang or ANR. **I-2** No lost or corrupted progress. **I-3** No double or missing reward, charge or consumed move/life. **I-4** After the interruption the game state equals the state an uninterrupted run would reach (for logic: same state hash, see replay checks). **I-5** No stuck input, stuck animation, black/blank screen, or unreachable UI. **I-6** Audio resumes sanely, no leftover music/SFX loops.

**Columns.** *Where*: `S` simulator/emulator is enough · `S>P` start on simulator, confirm on physical device · `P` physical device required (`BLOCKED-NEEDS-DEVICE` until a run-sheet returns) · `H` headless (automated with fault injection or a fake backend). *Run*: `M` every milestone build on Tier 1 devices · `R` every release candidate (at minimum A1, I1, A4, I4) · `X` extended, as time allows. *Phase*: when the case can first be run.

## How to induce the conditions (verify flags against the platform version in use)

| Condition | iOS (Simulator / device) | Android (emulator / device) |
|---|---|---|
| Background / foreground | Home gesture; `xcrun simctl launch` / `terminate` | `adb shell input keyevent KEYCODE_HOME`; relaunch with `adb shell monkey -p <pkg> 1` or the launcher |
| Process kill | swipe away; `xcrun simctl terminate`; Xcode Stop | `adb shell am force-stop <pkg>`; `adb shell am kill <pkg>` (only kills a backgrounded app, like the OS) |
| Memory pressure | Simulator: Device > Simulate Memory Warning; device: open several heavy apps | `adb shell am send-trim-memory <pkg> RUNNING_CRITICAL`; low-RAM device (A1) with many apps open |
| Do not keep activities | n/a | Developer options > "Don't keep activities", or `adb shell settings put global always_finish_activities 1` |
| Phone call | physical device only | emulator: `adb emu gsm call 5551234`, `adb emu gsm cancel`; real call on device |
| Network off / shaped | Airplane mode; Network Link Conditioner (device and Simulator via host) | Airplane mode; `adb shell cmd connectivity airplane-mode enable`; `adb shell svc wifi disable`, `svc data disable`; emulator `adb emu network speed gsm`, `network delay` |
| Fault injection (proxy) | mitmproxy / Charles with rules (drop, delay, 5xx, bad cert) | same, with proxy configured in Wi-Fi settings |
| Low storage | fill with large files (device); host disk limits (Simulator) | `adb shell dd if=/dev/zero of=/sdcard/fill bs=1M count=<n>`; delete after |
| Clock / timezone | Settings > General > Date & Time (turn off "Set Automatically"); Simulator follows host clock | Settings > Date & time (auto off); `adb shell settings put global auto_time 0` |
| Locale / font scale | Settings > Language & Region; `xcrun simctl spawn booted defaults write -g AppleLanguages '(ka)'` (verify) | Settings > Language; `adb shell settings put system font_scale 2.0`; `adb shell wm size`, `wm density` |
| Battery / thermal | Low Power Mode toggle | `adb shell dumpsys battery set level 5` (reset after); battery saver toggle; emulator extended controls |
| Doze | n/a | `adb shell dumpsys deviceidle force-idle` |

---

## INT-A Lifecycle: background, kill, resume

| ID | Scenario | Steps (short) | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-A01 | Background with idle board | select a tile, Home, wait 10 s, return | Board and counters unchanged; selection kept or cleanly cleared; input works; audio resumes | S | M | P2 |
| INT-A02 | Background during swap animation | swipe, immediately Home, return | Move applied exactly once; final board hash equals the headless result of the same move | S>P | M | P2 |
| INT-A03 | **Background mid-cascade** (at 1st, 3rd, last cascade step) | trigger a 4+ step cascade, Home at each step, return | Cascade completes to the same final board, score, moves and goal counters as uninterrupted; no skipped refill; no input accepted until settled | S>P | M | P2 |
| INT-A04 | Background during booster animation (each booster type, and combos) | as A03 | Same as A03; booster consumed once | S>P | M | P2 |
| INT-A05 | Background during level-complete fanfare / reward screen | win, Home during fanfare, return; also kill and relaunch | Reward granted exactly once; progress saved; no replay of reward; screen reachable | S>P | M | P2 |
| INT-A06 | Background on level-fail dialog (continue / buy moves prompt) | fail, Home, return | Dialog preserved; nothing purchased or auto-confirmed; life deducted once | S | M | P2 |
| INT-A07 | Background during loading (level / region assets) | start level, Home at once, return | Load completes or restarts safely; no black screen or hang | S>P | M | P2 |
| INT-A08 | Background in tutorial step | Home mid-step, return | Same step; no skipped or repeated steps | S | R | P2 |
| INT-A09 | Background in settings / store / collection | Home, return | Same screen and scroll position or a clean return to a parent screen; no stuck dialogs | S | R | P2 |
| INT-A10 | Resume after long background (5 s, 1 min, 5 min, 1 h, 24 h) | Home, wait, return; repeat with OS-killed process | Alive process: responsive within 1.5 s. Killed: cold start restores the in-progress level from autosave **(design: rule for in-progress levels and lives)** | S>P | M | P2 |
| INT-A11 | **Swipe-away (force quit) mid-cascade** | kill during cascade, relaunch | Last saved stable state loads; moves not double-counted; no free life; no crash on relaunch | S>P | M | P2 |
| INT-A12 | OS kills backgrounded app under memory pressure | background, load heavy apps / `am kill`, return | As A11 | P | R | P2 |
| INT-A13 | Memory warning in foreground | simulate memory warning / trim-memory during cascade | Caches freed, no crash, no visual corruption (textures reload), play continues | S>P | M | P2 |
| INT-A14 | Screen lock / unlock | lock mid-level, unlock after 30 s and 10 min | As A01; timers consistent | S>P | M | P2 |
| INT-A15 | Rapid foreground/background toggling | 20 toggles in 10 s, also mid-cascade | No crash, no duplicated events, no memory growth, state hash intact | S>P | R | P2 |
| INT-A16 | App switcher / recents overlay without leaving | open switcher mid-cascade, dismiss | Pauses or continues safely; no crash; no input glitch | S>P | R | P2 |
| INT-A17 | Android back button / gesture | press back on board, menus, dialog, loading, purchase sheet, root | Board: pause/quit-confirm, not instant exit, no lost progress; root: standard exit; dialogs dismissed first; no crash on any screen | S | M | P2 |
| INT-A18 | Multi-window / split-screen / Slide Over | resize window while playing (Android multi-window, iPad Split View, Slide Over) | Layout reflows or the app opts out cleanly; no crash; state kept **(design: supported or full-screen only)** | S>P | R | P2 |
| INT-A19 | "Don't keep activities" on | background, return | State restored as after a kill | S | R | P2 |
| INT-A20 | Doze / App Standby | force idle for hours (or overnight), return | Responsive; lives/timers correct; no crash | S>P | X | P4 |
| INT-A21 | Launch from notification / deep link / share sheet while app is in another state | open link when app is cold, backgrounded, mid-level | Goes to the right screen or ignores safely; mid-level progress kept | S | X | P4 |

## INT-B Calls and system overlays

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-B01 | Incoming call, declined, idle board | receive call, decline | Game pauses on focus loss; resumes; audio returns | P (emu: S) | M | P2 |
| INT-B02 | **Incoming call mid-cascade, answered** | call during cascade, answer, talk 30 s, hang up, return | As A03; audio resumes after the call | P (emu: S) | M | P2 |
| INT-B03 | Incoming call banner ignored (iOS banner does not background the app) | let banner appear and time out during swipe | No stuck drag or accidental swap; game paused or safe | P | R | P2 |
| INT-B04 | VoIP / FaceTime / WhatsApp call, Android call heads-up overlay | incoming VoIP during play | As B01 / B03 | P | R | P2 |
| INT-B05 | Notification banner / shade / Control Center pulled during a swipe | drag from top edge while dragging a tile | Touch cancel handled: tile snaps back, no mis-swap, no stuck selection | P | M | P2 |
| INT-B06 | Siri / Google Assistant invoked | hold side/home/power during cascade | As A03 | P | R | P2 |
| INT-B07 | Alarm or calendar alert fires | alarm during play | Game pauses/resumes safely; audio resumes | P | R | P2 |
| INT-B08 | Screenshot or screen recording starts | trigger during level | No effect on state; no crash | S>P | X | P4 |
| INT-B09 | System permission prompts | notification permission requested | Asked in context (not mid-cascade); denial is handled; game works without | S>P | R | P2 |
| INT-B10 | Low-battery system dialog / battery-saver prompt | at 20% / 10% during play | As B01; no crash | P | X | P4 |
| INT-B11 | Headphones / Bluetooth connect or disconnect | plug/unplug, BT connect mid-level | Audio reroutes; game continues (no forced pause, or per platform convention); no crash | P | R | P2 |
| INT-B12 | Floating windows: Android PiP video / chat bubbles over the board | overlay appears over board | Touches handled; no crash; game paused if unfocused | P | X | P4 |
| INT-B13 | Do Not Disturb / Focus on | enable during session | No behavioural change | S | X | P4 |

## INT-C Network

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-C01 | **Fresh install, launch with no network** | airplane mode before first launch | Game fully playable; no blocking dialogs; no infinite spinner; assets present | S>P | M | P2 |
| INT-C02 | Launch offline with existing save/account | airplane mode, launch | Plays; sync queued silently | S>P | M | P2 |
| INT-C03 | Network lost during a level | cut network mid-level | No visible change; progress saved locally | S | M | P2 |
| INT-C04 | Network lost during level-complete upload | cut at result screen | Local save done; upload retried later; no duplicate on retry | S + H | M | P2 |
| INT-C05 | Network lost mid-sync (upload and download) | cut during sync | Local save valid; next sync converges | H + S | M | P2 |
| INT-C06 | Reconnect after long offline (simulate 30 days of play) | play offline, reconnect | Merge follows backend policy; progress never decreases; no data loss | H + S | M | P2 |
| INT-C07 | Airplane mode toggled 10 times during sync | toggle repeatedly | No crash, no duplicate records, sync state machine recovers | S>P | R | P2 |
| INT-C08 | Wi-Fi to cellular handover during sync / purchase | switch networks | Request retried or fails cleanly; no duplicates | P | R | P4 |
| INT-C09 | Captive portal (HTTP 200 with HTML on API call) | proxy returns HTML | Treated as failure/offline; never parsed as data; no crash | H + S | M | P2 |
| INT-C10 | Very slow network (500 kbps, 2 s latency; 2G profile) | open store, sync, login | Timeouts with cancel; UI never frozen; play unaffected | S>P | R | P2 |
| INT-C11 | Server 5xx / 429 / 503 with Retry-After | fault proxy | Backoff, no hammering, no raw error text to player | H + S | M | P2 |
| INT-C12 | Malformed, empty or oversized response; server schema newer than client | fault proxy | Handled; "update required" for newer schema; local data never overwritten | H | M | P2 |
| INT-C13 | TLS failure (expired / untrusted certificate, MITM proxy) | proxy with untrusted cert | Connection refused; nothing sent; safe message | S | M | P2 |
| INT-C14 | Backend down for 24 h | block host | Game unaffected; backoff holds | H + S | R | P2 |
| INT-C15 | Network lost during sign-up, login, or account deletion | cut mid-request | No half-created account; deletion retried and confirmed; clear message | S>P | M | P2 |
| INT-C16 | IPv6-only (NAT64) network on iOS | set up NAT64 network (Apple documents the method) | Everything works (Apple review runs apps in this environment, **UNVERIFIED current policy**) | P | R | P4 |
| INT-C17 | VPN on/off, proxy configured | toggle during session | No crash; store/backend reachable or fail cleanly | P | X | P4 |

## INT-D Purchases, ads, consent

Money cases are **S1** if they fail. See `test-strategy.md` section 13 for tooling (StoreKit testing, sandbox, license testers). "Delivered" means the entitlement or currency is in the player's state and saved.

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-D01 | Network lost before purchase sheet opens | offline, tap Buy | Clear message; nothing charged; button recovers | S | M | P4 |
| INT-D02 | **Network lost after payment confirmed, before delivery** | confirm payment, cut network | On reconnect (or next launch) delivered **exactly once** | S>P | M | P4 |
| INT-D03 | Airplane mode toggled while payment sheet is open | toggle | Sheet result handled; no double charge; state consistent | S>P | M | P4 |
| INT-D04 | **App killed with payment sheet open / after payment before finish/acknowledge** | kill at each moment, relaunch | Transaction recovered; delivered once; finished/acknowledged (Google refunds unacknowledged purchases after 3 days, **UNVERIFIED**) | S>P | M | P4 |
| INT-D05 | Background during purchase (bank app / 3-D Secure) | switch apps, return | Purchase completes; delivered once | P | M | P4 |
| INT-D06 | Incoming call during purchase | call during sheet | Resumes; delivered once or cleanly cancelled | P | R | P4 |
| INT-D07 | Double-tap / rapid tapping Buy | tap 10 times fast | One sheet, one transaction | S | M | P4 |
| INT-D08 | Pending purchase (Ask to Buy / slow payment method) | approve later, with app closed | "Pending" UI; no delivery until approved; delivered on approval, once | S>P | M | P4 |
| INT-D09 | Declined payment / insufficient funds | test card "always declines" | No delivery; clear message | S>P | M | P4 |
| INT-D10 | Restore purchases: fresh install; second device; offline | restore in each case | Entitlements restored; offline gives a clear message | S>P | M | P4 |
| INT-D11 | Refund / revocation while running and while closed | refund in store test tools | Entitlement removed (or per design); no crash | S>P | R | P4 |
| INT-D12 | Purchase with low storage / failing save | fill storage, buy | Entitlement persisted or retried; never lost | S>P | R | P4 |
| INT-D13 | Language switch while purchase pending | switch en/ka | Delivered; strings update | S | R | P4 |
| INT-D14 | Store-country / currency change | change store region | Localised price shown; GEL and other currencies render (glyphs) | P | R | P4 |
| INT-D15 | Device clock changed during purchase / validation | set clock +1 day | Validation independent of device clock | S>P | R | P4 |
| INT-D16 | Reinstall after purchase | reinstall | Non-consumables restored; consumable balance per cloud/design | S>P | M | P4 |
| INT-D17 | Purchases restricted by OS (Screen Time / parental controls) | enable restriction | Store disabled with message; no crash | P | R | P4 |
| INT-D18 | Device without Google Play Services / Play Store | e.g. Huawei, or emulator image without Play | Launch ok; billing/ads/sign-in disabled gracefully | P | R | P4 |
| INT-D19 | Rewarded ad interrupted: background, call, network loss, closed early | interrupt during ad | Reward only on completion, once; game state intact | P | R | P4 |
| INT-D20 | Ad SDK fails or no fill at launch | block ad hosts | Game starts normally; no blocking | S | M | P4 |
| INT-D21 | Consent dialog (UMP / ATT) interrupted by background or kill | kill during dialog | Re-shown; no tracking before consent | S>P | R | P4 |

## INT-E Save, storage, kill

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-E01 | **Kill during save (stress)** | QA menu "save stress" (save every 100 ms); force-stop at random moments, 100 iterations | After every relaunch the save is valid: either old or new state, never empty/corrupt | S>P | M | P2 |
| INT-E02 | Crash injected at each atomic-save stage | `crash_at("save:after_tmp_write")` etc. | Loader returns old or new state | H | M | P1 |
| INT-E03 | Truncated, zero-length, or garbage save | edit file in app container | Falls back to `.bak` or fresh state with message; no crash | H + S | M | P1 |
| INT-E04 | Save missing but cloud save exists | delete local save | Restore offered; progress recovered | S | R | P2 |
| INT-E05 | **Low storage during play** | fill device to < 5 MB free; complete a level | Save failure surfaced non-fatally; game continues; retried; no corrupted file | S>P | M | P2 |
| INT-E06 | Low storage during content download (region packs, if any) | fill storage | Clear message; resumable; no half-installed region | S>P | R | P3 |
| INT-E07 | Save directory unwritable | fault injection | Handled; no crash | H | R | P1 |
| INT-E08 | Downgrade: older build opens a newer save | install older build over newer data | Refuses to load, keeps file untouched, shows message | H + S | R | P2 |
| INT-E09 | Upgrade from every previous release fixture | load each `vN` fixture | Migrates correctly; progress identical | H + S | M | P1 |
| INT-E10 | Platform backup/restore (iCloud / iTunes, Android Auto Backup) to a new device | restore backup | Save loads or is intentionally excluded; no stale device-bound tokens | P | R | P4 |
| INT-E11 | Clear app data / delete and reinstall | clear data | Fresh state; cloud restore works if signed in | S | M | P2 |
| INT-E12 | Save when entering background | background mid-level on A1 | Save completes before suspension; < 50 ms; contents correct after kill | S>P | M | P2 |
| INT-E13 | Concurrent saves (level end plus background at the same instant) | trigger both | No corruption; last-writer wins deterministically | H | M | P1 |
| INT-E14 | Device hard power-off / battery death mid-level | long-press power | Relaunch restores | P | R | P4 |

## INT-F Clock and timers (if lives, regen timers, daily rewards or timed events exist)

Proposed policy to be confirmed **(design/backend)**: server time is authoritative when online; offline uses wall-clock with sanity bounds (never negative elapsed time, always capped); any exploit possible offline is corrected at next sync. Platform monotonic clocks may not advance while the device sleeps (verify what Godot uses), so they cannot be the only source for offline elapsed time.

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-F01 | Clock forward +1 h, +1 day, +1 year (auto time off) | lose lives, change clock, reopen | No crash/overflow; lives never exceed cap; no refill beyond design rule | S | M | P2 |
| INT-F02 | Clock backwards (-1 day, year 2000) | change clock | No negative remaining time or lock-out; no extra lives; recovers when clock is restored | S | M | P2 |
| INT-F03 | Clock to 2099 then back | set 2099, open app, set back | No permanently stuck timer (a "last seen" in the future must not freeze regen) | S | M | P2 |
| INT-F04 | Timezone change and DST transition | change zone (+4 to -8), cross DST | Timers use UTC; daily reset per design; nothing granted or lost | S | R | P2 |
| INT-F05 | Toggle "Set automatically" off/on | toggle | Same as F01/F02 | S | R | P2 |
| INT-F06 | **Airplane mode + manual clock forward, then reconnect** | exploit attempt | Server time reconciles; lives corrected per policy; no data loss | S>P | M | P2 |
| INT-F07 | Background/foreground at the regen boundary (+/- 1 s) | time it with the QA time injection | Exactly one life granted | S + H | M | P2 |
| INT-F08 | Timer display drift | keep foreground 2 h | Matches wall clock within 1 s; updates immediately on resume | S | R | P2 |
| INT-F09 | Device asleep longer than regen interval | lock, wait, unlock | Lives granted on resume | P | M | P2 |
| INT-F10 | Daily reward at 23:59 / 00:00 local | set clock to the boundary | Not claimable twice; per design | S | R | P2 |
| INT-F11 | Device vs server clock skew of 10+ minutes | skew device clock | Server time wins when online; no false "expired" | S | R | P2 |
| INT-F12 | Year boundary / leap day for events | set clock | Event timers correct | S | X | P4 |
| INT-F13 | Timed event expires while its screen is open | wait for expiry | Clean state change; no reward after expiry | S | R | P3 |
| INT-F14 | Local notifications for regen (if any) | change clock, kill app | Scheduled/cancelled correctly; no stale notifications | S>P | R | P3 |

## INT-G Language, locale, display settings

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-G01 | **Language switch en to ka (and back) mid-level** | open settings from the pause menu, switch | All visible text updates immediately; layout reflows without overflow; board, score, moves, goals unchanged; continuing play still matches the replay hash **(design: whether switching is possible mid-level)** | S | M | P2 |
| INT-G02 | Language switch mid-cascade (if reachable) | switch while cascading | Deferred or safe; no crash; cascade result unchanged | S | R | P2 |
| INT-G03 | Switch with a dialog open (level complete, store, pending purchase) | switch | Dialog text updates; buttons work | S | R | P2 |
| INT-G04 | OS language changed while the app is in the background | change system language, return | In-app choice persists, or follows OS per design; never a mixed-language UI | S>P | R | P2 |
| INT-G05 | First launch under OS language ka, en, other (ru, de, ...) | set OS language, fresh install | ka maps to ka (`ka`, `ka-GE`, `ka_GE`); others to en; later in-app choice never overridden | S>P | M | P2 |
| INT-G06 | Missing translation key | build with a key removed | Falls back to en; no raw key shown | H + S | M | P2 |
| INT-G07 | Georgian text, every dialog, smallest viewport (I2) and low-end device (A1) | string gallery plus manual pass | No overflow, clipping, overlap; ascenders/descenders intact | S>P | M | P2 |
| INT-G08 | Large OS text (Android font scale 2.0; iOS Larger Text / Display Zoom) | set maximum | Layout survives, or the game ignores scale as designed | S>P | R | P2 |
| INT-G09 | Dark/light mode toggle while running | toggle | Legible; no crash; if the game is theme-fixed, unchanged | S | X | P2 |
| INT-G10 | Device rotation, orientation lock off | rotate on phone and tablet | Phone stays portrait; tablet per design; no stretched UI or crash | S>P | M | P2 |
| INT-G11 | Display size / density change mid-run | `wm size`, Display Size setting | Layout and safe area recompute; no crash | S | X | P2 |
| INT-G12 | Georgian keyboard / IME in any text field (player name) | type, paste, long text, emoji, max length | Composition works; limits enforced; glyphs render | S>P | R | P2 |
| INT-G13 | Number/date/currency formatting with OS region mismatched to language | e.g. region US, language ka | Consistent, no raw format strings | S | X | P2 |
| INT-G14 | Right-to-left system language (e.g. Arabic) | set OS language | No crash; layout intact (stays LTR or mirrored by design) | S | X | P4 |

## INT-H Input and navigation

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-H01 | **Edge swipes on bottom row / near home indicator or gesture bar** | start swipes on bottom-row tiles; gesture nav and 3-button nav | Swaps register; OS gestures not triggered accidentally; booster bar not overlapped by the indicator | P | M | P2 |
| INT-H02 | Left/right edge swipes on edge columns (back gesture) | swipe from edge tiles | Board swipe wins or back gesture handled per design; no accidental exit | P | M | P2 |
| INT-H03 | Multi-touch: second and third finger during a swipe | two/three fingers | No double swap, no undefined state | P | M | P2 |
| INT-H04 | Touch cancelled by system gesture mid-drag | interrupt with notification pull | Tile snaps back; no stuck selection | P | M | P2 |
| INT-H05 | Input during cascade / animations | tap and swipe while settling | Ignored or queued per design; moves counter never corrupted | S>P | M | P2 |
| INT-H06 | Rapid tapping (20 taps/s) on tiles and buttons | tap storm | No crash; no double spend of moves or currency | S>P | M | P2 |
| INT-H07 | Touches in notch / cutout areas, palm touches | touch near cutout | Ignored or harmless | P | R | P2 |
| INT-H08 | Drag out of the board then release; diagonal swipe; long press | gestures | Cancels cleanly; diagonal resolves to a defined axis | S>P | M | P2 |
| INT-H09 | Hardware keyboard, mouse/trackpad, controller (iPad/Android) | attach and use | No crash; ignored or supported by design | P | X | P4 |
| INT-H10 | VoiceOver / TalkBack / Switch Control on while playing | enable | No crash; menus operable (scope per accessibility spike) | P | R | P2 |
| INT-H11 | Android predictive back (Android 14+) | back gesture preview on screens | Consistent with A17; no crash | P | R | P2 |
| INT-H12 | Samsung palm-swipe or three-finger screenshot gesture | trigger | No effect | P | X | P4 |

## INT-I Device state

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-I01 | Battery saver / Low Power Mode | enable, play 10 min | Runs (frame cap acceptable); no stuck animations; logic unaffected | P | M | P2 |
| INT-I02 | Very low battery, charger plug/unplug mid-cascade | battery < 5%, plug/unplug | No crash or glitch | P | X | P4 |
| INT-I03 | Thermal throttling | 30+ min in warm conditions on A1 and I1 | Graceful frame-pacing degradation; no crash; thermal state logged | P | R | P4 |
| INT-I04 | Silent switch, ringer mode, volume | toggle during play | SFX/music respect the setting; unmute resumes audio | P | M | P2 |
| INT-I05 | Audio focus: other app playing music at launch; call ducking | play music, launch game | Behaviour per design (mix, duck, or pause); no stuck audio | P | R | P2 |
| INT-I06 | Screen timeout | idle in menu 30 s; during play | Screen stays on during play, may sleep in menus; no battery drain bug | P | R | P2 |
| INT-I07 | 90/120 Hz and adaptive refresh | A3, A4, I4 | Game speed identical (time-based); frame pacing even | P | R | P2 |
| INT-I08 | RAM pressure: 10 heavy apps open, return | open many apps | Restores as after a kill | P | R | P2 |
| INT-I09 | Foldable fold/unfold mid-level | emulator posture change | Layout recomputed; state intact | S | X | P4 |
| INT-I10 | External display / AirPlay / Chromecast / screen mirroring | start mirroring | No crash | P | X | P4 |
| INT-I11 | OS accessibility settings: Reduce Motion, "Remove animations", Bold Text, Increase Contrast, Reduce Transparency | enable each | Honoured or ignored safely; reduce-motion setting works (RC-A-04) | S>P | R | P2 |

## INT-J Install, update, environment

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-J01 | Fresh install, first launch | install, launch | No crash; permission prompts deferred; all assets available offline | S>P | M | P2 |
| INT-J02 | Update over previous build | install old, play, update | Progress intact; no re-tutorial; settings kept | S>P | M | P2 |
| INT-J03 | Uninstall and reinstall | remove, install | Local data gone; cloud restore works if signed in | S>P | M | P2 |
| INT-J04 | Install with very low free storage | < 500 MB free | Installs and launches, or OS error; no half-state | P | X | P4 |
| INT-J05 | 100 cold-start cycles | launch, swipe-away x100 (script) | No crash; save and log size do not grow | S>P | R | P2 |
| INT-J06 | Store country change / VPN | change region | Prices, availability, content behave; app works | P | X | P4 |
| INT-J07 | Notification permission: deny, later allow | deny, then enable in OS settings | Game works; notifications start working; scheduling follows A/F rules | S>P | R | P3 |
| INT-J08 | Rooted/jailbroken or sideloaded build | run | No crash (anti-cheat posture is a design call) | P | X | P4 |

## INT-K Soak and repetition

| ID | Scenario | Steps | Expected | Where | Run | Phase |
|---|---|---|---|---|---|---|
| INT-K01 | **60-minute continuous play** (UI monkey / bot in QA build) | run on A1, I1, A3, I4 | No crash; memory growth within budget; frame time within targets (`test-strategy.md` section 9) | P | R | P2 |
| INT-K02 | 200 level start/quit cycles | script | Memory and handle counts flat | S>P | R | P2 |
| INT-K03 | Bot-played moves with background/foreground every 30 s | bot + interruption script | No divergence in state hash; no crash | S>P | R | P2 |
| INT-K04 | **Replay determinism under interruption** | replay golden set with pause/resume injected at random points | Final hash identical to uninterrupted replay | H + S>P | M | P1 |
| INT-K05 | 500 save/load cycles | loop | File size stable; state identical | H | M | P1 |

## Reporting
Each run records: build, device, OS, case id, result (`PASS` / `FAIL` / `BLOCKED` / `N/A`), evidence path, and bug id for each failure (`bugs/README.md`). Cases that cannot be executed by QA directly are issued as a device run-sheet (`docs/qa/runs/`) and recorded `BLOCKED-NEEDS-DEVICE` until returned.
