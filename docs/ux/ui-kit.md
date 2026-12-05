# UI kit v0 — layout tokens and component rules

**Status:** current for layout, sizes and behaviour (colours are neutral placeholders until the painter's art bible lands, M5). Cleaned 2026-12-05: lives/coin wording, the Language segmented control, the third booster slot and the Restart button label removed.

Owner: ux-ui-designer. Machine-readable values: `client/data/ux/tokens.json` (the source of truth; this file explains it). Screens: `screens.md`. Flows: `flows.md`. **M3 delta (Khinkali bar, ad button, fail flow, settings, resume): `m3-screens.md`.** Accessibility and fonts: `accessibility-and-typography.md`.

**Scope of v0**: layout, behaviour, sizes. **Not in v0**: colour palette, ornament, final fonts' look, icon style. Those come from the painter's art bible (`docs/art/art-bible.md`, **planned, M5, does not exist yet**); when it lands, only the `colors` block of `tokens.json` and the 9-slice textures change. Colours here are neutral greys on purpose.

## 1. Units, scaling, sizes to test

- **Unit**: `pt`. 1 pt = 1 px of the Godot base viewport.
- **Reference viewport**: 390 × 844 pt (iPhone 14 / 15 class).
- **Godot project settings** (for `game-developer` to confirm): base size 390 × 844, stretch mode `canvas_items`, aspect `expand`, orientation portrait. `expand` keeps the base size as the minimum and grows the other axis, so tall phones get more height and tablets get more width. (`keep_width` would give a tablet *less* height than a phone.)
- **Content column**: UI lives in a column of at most **430 pt** centred on screen. Wider screens (tablets, folded phones) show scenery on both sides; the column never stretches.
- **Test sizes** (all four must work, no scrolling on gameplay): small 360 × 740, reference 390 × 844, large 430 × 932, tablet 768 × 1024.
- **Art scale**: author UI textures at 3× pt. Texture margins in Godot are source pixels, so `margin_px = margin_pt × 3`.

## 2. Layout grid and spacing

- 4 pt base unit. Screen side margin 16 pt (12 pt on screens ≤ 360 wide). Popup side margin 24 pt.
- Spacing scale (token → pt): `1`=4 · `2`=8 · `3`=12 · `4`=16 · `5`=20 · `6`=24 · `8`=32 · `10`=40 · `12`=48 · `16`=64. Use only these. Gap between adjacent tap targets ≥ 8 pt.
- Vertical rhythm inside popups: title → 12 → body → 16 → buttons, buttons separated by 12.

## 3. Safe areas (rules)

Source: `DisplayServer.get_display_safe_area()` converted into viewport coordinates through the viewport's final transform (stretch scaling changes the numbers); cutouts via `get_display_cutouts()`. Re-read on every size change.

1. Backgrounds and scenery bleed under the status bar, notch and home indicator. Controls and informational text never do.
2. Top bars place content below `max(topInset, 24)`; bottom bars add `max(bottomInset, 8)` padding.
3. No tap target within 16 pt of the bottom screen edge outside the safe area (gesture navigation).
4. Popups and sheets are centred in / anchored to the safe area, not the raw screen. Sheet content bottom padding includes the bottom inset.
5. Fallback if the OS reports nothing: top 24, bottom 16.
6. Reference insets for design: 390 × 844 → top 47, bottom 34; 360 × 740 → 24 / 16; 430 × 932 → 59 / 34; 768 × 1024 → 24 / 20.
7. One reusable `SafeAreaContainer` (client) applies these as margins; no screen computes insets by itself.

## 4. One-handed zones (portrait)

```
+------------------------------+  y = 0
|  status bar / notch          |
|  TOP 20 %  read-only status  |  Khinkali, moves, goals, level label
|------------------------------|
|  MIDDLE 40 %  board / content|  drag-swap targets, reading area
|------------------------------|
|  BOTTOM 40 %  thumb zone     |  primary buttons, pause, boosters,
|                              |  tab bar, sheet actions
|  home indicator              |
+------------------------------+
```

Rules: the primary action of every screen is in the bottom 40 %. Nothing destructive is in the top corners. Close buttons are top right by convention but every popup also closes with Back. Two-hand-only gestures (pinch, two-finger drag) are never required.

## 5. Typography tokens

Font choice and licences: `accessibility-and-typography.md`. Sizes are in pt and multiplied by the Text size setting (Normal 1.0, Large 1.25, Extra large 1.5).

| Style | Size / line height | Weight | Typical use |
|---|---|---|---|
| caption | 12 / 16 | 500 | badges, helper lines, tab labels. Smallest text allowed anywhere |
| label | 14 / 20 | 600 | pills, group headings, chips |
| body | 16 / 24 | 400 | paragraphs, list rows |
| bodyLarge | 18 / 26 | 400 | goal numbers, node numbers |
| titleSmall | 20 / 28 | 600 | popup titles, screen titles in bars |
| title | 24 / 32 | 700 | big popup titles |
| headline | 28 / 36 | 700 | win / fail headings |
| display | 36 / 44 | 700 | splash, region names on intro cards |
| hudNumber | 32 / 36 | 700, tabular figures | moves counter and big counters (scale capped at 1.3) |
| button | 18 / 24 | 700 | primary / secondary buttons |
| buttonSmall | 16 / 22 | 600 | small buttons |

**Georgian (ka) rules**
- Never all-caps, never letter-spacing. (Mtavruli, the capital forms, exist only for all-caps typography and font support is uneven.)
- Line height at least 1.5× size for body text; check against the chosen font's vertical metrics in the font spike (Mkhedruli has tall ascenders and descenders).
- Georgian strings are longer than English. Budget **+40 %** until `cultural-lead` supplies measured strings.
- Always plan for 2-line labels; allow 3 lines for body text. Labels wrap, containers grow. Never fixed-width labels, never ellipsis on anything the player must read (names of recipes and garments wrap instead).
- Numerals: digits are Arabic numerals. Decimal and thousands separators follow the locale (`UNVERIFIED`: confirm the ka convention with `cultural-lead`).

**Label rules**
- Button labels: verb or short noun phrase, up to 2 lines, centred.
- Tab labels: one word. If ka needs 2 words the tab bar keeps the icon and wraps the label to 2 lines (tab bar height already allows it).
- Text on illustrated backgrounds always sits on a plate or scrim (contrast, see accessibility doc).

## 6. Radii

`none` 0 · `xs` 4 · `sm` 8 · `md` 12 · `lg` 16 · `xl` 24 · `pill` 999 · `tile` 10 (placeholder; the painter's silhouettes override).

Mapping: buttons `lg` (small buttons `md`), cards `md`, popups `xl`, sheets `xl` on the top corners only, pills and toasts `pill` / `md`, toggles `pill`.

## 7. Touch targets

- Hit area ≥ **44 pt** (iOS minimum) in both dimensions; recommended 48 pt (Android). A visual element may be smaller than its hit area (icons: 24–28 pt glyph in a 48 pt target), never the reverse.
- Primary CTA height 56. Booster slot 64 (minimum 56). Close button 44 visual / 48 hit. Level node 56, current node 64. List rows ≥ 56.
- Gap between adjacent targets ≥ 8 pt.
- **Tile pitch ≥ 44 pt.** `pitch = (columnWidth − 2×12 − 2×4) / columns` (12 pt side margins, 4 pt board padding). The board is up to **8 columns × 9 rows** (owner cap). At 360 pt wide 8 columns give 41 (accepted below 44: a swipe only needs the tile grabbed and tap-tap is the alternative); at 390: 44.8; at 430 and on tablets (column capped at 430): 49.8. Boards with fewer columns get a larger pitch.
- Swipes: 16 pt movement threshold, direction decided by the dominant axis. Tap-tap swapping is always supported as an alternative to dragging.

## 8. Colour (neutral placeholders)

Grey ramp `grey.0 … grey.1000` and semantic roles are in `tokens.json`. Painter replaces values, keeps keys.

| Role | Value | Notes |
|---|---|---|
| background | #EBEBEB | screen base |
| surface / surfaceRaised / surfaceSunken | #FFFFFF / #F5F5F5 / #DADADA | popups, cards, wells |
| boardBackground | #DADADA | tile contrast is defined against this |
| textPrimary / textSecondary / textDisabled | #1A1A1A / #4D4D4D / #8F8F8F | |
| primary / primaryPressed / textOnPrimary | #333333 / #1A1A1A / #FFFFFF | |
| border / borderStrong / borderSubtle | #666666 / #333333 / #C4C4C4 | |
| tileOutline | #1A1A1A | 2 pt around every tile |
| scrim | rgba(0,0,0,0.60) | behind popups |
| success / warning / danger | identical greys | deliberately the same: status uses icon + text |

Measured contrast (WCAG 2.1): textPrimary on surface 17.4:1; on boardBackground 12.45:1; textSecondary on surface 8.45:1; textOnPrimary on primary 12.63:1; border on surface 5.74:1; tileOutline on boardBackground 12.45:1; textDisabled on surface 3.23:1 (exempt, kept ≥ 3:1). Re-run when any value changes.

**Rule**: no state or status is carried by colour alone (padlock icon, check mark, thick border, dashed border, numeral, text).

## 9. Buttons

### Sizes
| Size | Min height | Padding X / Y | Min width | Text |
|---|---|---|---|---|
| large | 56 | 24 / 12 | 160 | button |
| medium | 48 | 20 / 10 | 120 | button |
| small | 40 visual, 44 hit | 16 / 8 | 88 | buttonSmall |

Width = `min-width` + grows with the label up to 100 % of the container. Height = `min-height` + grows with a 2-line label. Never fixed width or fixed height.

### Variants
| Variant | Use | Look (greyscale) |
|---|---|---|
| primary | The one main action per screen (Play, Next level, Try again) | dark fill, light text, 2 pt border, 4 pt "lip" under the button |
| secondary | Second action (Map, Leave level, Back to map) | light-grey fill, dark text, 2 pt border |
| tertiary | Low-priority (Replay, Not now, Cancel in sheets) | text only, underlined, 44 pt hit area |
| destructive | Confirms that lose data or spend something (Quit level, Delete) | white fill, 3 pt double border, warning icon before the label. Label names the action, never "OK" |
| ad | A rewarded ad (M3: +5 moves, +1 Khinkali) | primary shape with an **ad badge** (`ui.ad.label`, ≥ 24 pt, 1 pt border, icon 16) inside the button, left of the label. No timer, no glow. See `m3-screens.md` |
| icon | Gear, pause, back, jump-to-current | 48 × 48, 2 pt border, glyph 24–28 |
| close | Every popup, sheet and offer | 36 pt round glyph in a 48 pt hit area, 12 pt from the top-right corner, visible on the first frame |
| toggle | Settings switches | 52 × 32 track, 48 pt hit area, text ON / OFF inside the track |
| segmented | Text size | rows ≥ 48 pt, selected = filled + check icon, wraps to two rows if labels do not fit |

### States (every variant)
| State | Cue that does not rely on colour | Notes |
|---|---|---|
| default | — | |
| pressed | moves down 2 pt (lip shrinks) + darker fill + light haptic | Reduce motion: no movement, a 2 pt inner outline instead |
| focused (keyboard, controller, switch access) | 3 pt black outer ring + 2 pt white inner gap, visible on any background | always visible, never suppressed |
| disabled | dashed 2 pt border + lowered text contrast | a short text next to it says why (offline). Stays focusable so screen readers announce it as unavailable plus the reason |
| loading | spinner before the label, label stays, width does not change, input blocked | 10 s timeout → error state with Try again |
| selected (toggle, segment, option) | 4 pt border or filled + check icon + `[ui.selected]` for screen readers | |

### Other components
- **Booster slot**: 64 × 64, icon + count badge (≥ 22 pt circle with numeral). Count 0 → dashed border, disabled, no "+" (boosters are earned only). Selected (target mode) → 5 pt border.
- **Goal chip**: ≥ 72 × 56, shape icon 32 + number; completed → check icon replaces the number and the border becomes dashed.
- **Level node**: 56 pt circle with number. States: locked (dashed border + padlock), unlocked (solid border), current (64 pt with double ring, bobbing arrow unless reduce motion), completed (filled + stars below as shapes). Path: solid to the current node, dotted beyond.
- **Moves counter**: bordered box, hudNumber, label above. At ≤ 5 moves: 5 pt double border + warning icon.
- **Khinkali bar** (the lives display): 3 glyphs, 32 pt (compact 20 pt), full solid / empty dashed, `mm:ss` countdown; spec in `m3-screens.md` §1. There is no coin pill.
- **Tab bar** (M4 future; Map · Album): 64 pt + bottom inset, 2 items min 72 pt wide, icon 28 + 1-word label; current = top bar accent + bold label (not colour). Numeric badge for new items.
- **Top bars**: map 52 pt, HUD 64 pt (inside the safe area).
- **Popup**: ≤ 342 pt wide, max height 80 % of the safe area then scrolls, padding 24, Close X top right, buttons stacked full width, 12 pt apart.
- **Bottom sheet**: full column width, top corners `xl`, bottom padding includes the inset, Close X top right.
- **Toast**: ≥ 48 pt, ≤ 342 wide, 3 s, bottom above the tab bar; never the only carrier of required information.
- **Banner**: persistent inline strip (offline), 44 pt min.

## 10. 9-slice panel specs (pt, at 3× source pixels multiply by 3)

| Panel | Source size | Margins L / T / R / B | Content padding | Min size | Edge mode |
|---|---|---|---|---|---|
| popup | 96 × 96 | 28 / 28 / 28 / 28 | 24 | 200 × 120 | tile_fit (ornament edge) |
| card | 64 × 64 | 16 / 16 / 16 / 16 | 12 | 96 × 96 | stretch |
| button | 72 × 56 | 20 / 20 / 20 / 28 | 24 × 12 | 88 × 40 | stretch (deeper bottom margin holds the lip) |
| tab bar | 64 × 72 | 0 / 24 / 0 / 0 | 0 × 8 | 64 × 64 | tile_fit, ornament band in the top 24 |
| toast | 64 × 48 | 20 / 20 / 20 / 20 | 16 × 12 | 96 × 48 | stretch |
| progress bar | 32 × 16 | 8 / 0 / 8 / 0 | 0 | 16 × 16 | stretch |
| tile slot | 52 × 52 | none | — | — | single sprite, not 9-slice |

Rules for the painter: ornament (Georgian border patterns) sits in the fixed corner regions or in a `tile_fit` edge, never in a stretched centre. Slice margin ≥ corner radius + stroke width. Every panel must still look right at its min size with a label 1.4× longer.

## 11. HUD layout budget (gameplay, S07)

Heights: top bar 64 · goal strip 72 · bottom bar 96 + bottom inset · board frame = 9 rows × pitch + 8 (8 × 9 board).

| Viewport | Insets T / B | Board pitch | Board W × H | Free vertical space (scenery) |
|---|---|---|---|---|
| 360 × 740 | 24 / 16 | 41.0 | 336 × 377 | 91 |
| 390 × 844 | 47 / 34 | 44.8 | 366 × 411 | 120 |
| 430 × 932 | 59 / 34 | 49.8 | 406 × 456 | 151 |
| 768 × 1024 (column 430) | 24 / 20 | 49.8 | 406 × 456 | 292 |

Bottom bar horizontal check at 360: margin 16 + pause 48 + gap 16 + 2 boosters × 64 + 1 gap × 12 + margin 16 = 236 ≤ 360.
Extra vertical space is scenery for the painter, never extra UI.

## 12. Motion defaults (proposal to animator)

Durations: fast 120 ms · base 200 · slow 320 · popup in 220 · popup out 160. Easing: standard cubic-bezier(0.2, 0, 0, 1). Reduce motion: decorative → 0; functional → 0.5×; popups crossfade 100 ms; no shake, parallax, looping idle or pulsing; no more than 3 flashes per second at any time. `docs/art/motion-spec.md` overrides these.

## 13. Implementation notes for Godot (client)

- A `UiTokens` autoload parses `tokens.json` once; a `ThemeBuilder` creates the `Theme` (type variations `Button/primary`, `Button/secondary`, …) from it. Scenes do not contain literal sizes.
- Use containers (`MarginContainer`, `VBox/HBoxContainer`, `PanelContainer`) and anchors, not absolute positions. Labels use `autowrap_mode = WORD_SMART` and no `clip_text`.
- Weights come from one variable font via `FontVariation` (see the font recommendation).
- Do not call `to_upper()` on ka strings. If a style needs capitals, `cultural-lead` supplies a separate string.
- Text size setting rescales font sizes through the theme (one place), not per node.
- String keys: `ui.*` (UI chrome), `region.<id>.*`, `content.<kind>.<id>.*` (cultural-lead), `a11y.*` (screen-reader labels).
- Every interactive `Control` sets `focus_mode` and a visible focus stylebox; every icon-only button has an accessible name key.

## 14. Text-expansion test (QA / client)

1. Run each screen with a debug mode that pads every string by 40 % (the prototype's *ka* mode does this).
2. Repeat at Text size Large and Extra large.
3. Pass = nothing clipped, nothing overlapping, every target still ≥ 44 pt, primary action still visible without scrolling on S06, S10, S11, S12 at Large.
