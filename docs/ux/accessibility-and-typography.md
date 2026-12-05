# Accessibility requirements and Georgian typography — v0

**Status:** current (requirements and font choice). Cleaned 2026-12-05: purchase and lives wording, the language screen and the English-UI Latin pairing removed. Priority tags P1/P2/P3 mean: P1 = must exist from M1, P2 = by M3-M4, P3 = production (M5+). The font is decided (Noto Sans Georgian + Noto Sans for numerals and Latin, owner decision 2026-12-03); B2 and B5 are the research behind it.

Owner: ux-ui-designer. Research date: 2026-12-03 (web sources cited at the end; facts marked `VERIFY` need a check against the actual font file or device in the P1 spike).

Targets: WCAG 2.1 AA where it applies to a game UI, plus the platform guidance (Apple HIG, Material) and the Game Accessibility Guidelines for the parts WCAG does not cover (tile readability, input, audio). Priority tags: **P1** = must exist in the prototype, **P2** = vertical slice, **P3** = production.

---

## Part A — Accessibility requirements

### A1. Tiles: shape first, colour second (P1, hard requirement)

| ID | Requirement | Verification |
|---|---|---|
| A-01 | Every tile type in a level's set has a **unique outer silhouette** or a unique high-contrast interior mark. Colour may reinforce but never distinguish. | Greyscale screenshot test + colour-vision-deficiency (CVD) simulation (protanopia, deuteranopia, tritanopia, achromatopsia) at real size: a tester can name all types. |
| A-02 | Luminance is also varied across the set (light, mid, dark fills) so the types differ in a greyscale view. | Same greyscale test. |
| A-03 | Each tile has a dark outline (≥ 2 pt, 12:1 against the board in the greyscale tokens) so the silhouette keeps ≥ 3:1 contrast with the board background whatever its fill. | Contrast check on outline vs board; light fill #F5F5F5 on #DADADA is only 1.28:1, which is why the outline is mandatory. |
| A-04 | Tile pitch ≥ 44 pt; interior details ≥ 2 pt stroke at 44 pt; no detail that needs colour to be seen. | Painter's export check at 44 px. |
| A-05 | **Maximum 6 tile types per level** until proven otherwise (silhouette classes below). `ASSUMPTION` for the game designer. | GDD level format. |
| A-06 | Special tiles and boosters on the board (line, bomb, colour-clear…) are identified by shape or pattern, not by colour or glow alone. | Painter + QA. |
| A-07 | Selection, hint, invalid move and target-mode highlights use thickness, shape or pattern (4 pt outline, crossed-out outline), never a hue change alone. | QA. |
| A-08 | Goal icons reuse the exact tile silhouettes, so the goal strip reads the same as the board. | Design review. |
| A-09 | Option **Tile symbols** (P2): small numeral or glyph badge on each tile type. For players for whom even good shapes are hard (low vision, small screens). | In Settings, S13. |

**Silhouette classes** (a vocabulary for the painter; each class must be distinguishable from the others at 44 pt): disc · tall oval / teardrop · wide lens / boat · triangle / cluster · crescent / half-moon · squared pillow / jar. Six classes → the cap of 6 in A-05.

**Illustrative mapping from the seed foods** (`UNVERIFIED`, `painter` and `cultural-lead` decide; shown only to prove six distinct silhouettes exist per set): round flat bread or lobiani → disc; churchkhela or qvevri → tall oval / teardrop; Adjaruli khachapuri → wide lens / boat; grape cluster → triangle; shoti bread → crescent; kubdari or a jar of preserves → squared pillow.

**Automated check suggested for the painter's SVG pipeline** (agents can script it): rasterise each tile's silhouette mask at 44 px, compute pairwise intersection-over-union, flag pairs above 0.75 (starting value; tune in playtests with colour-blind players).

### A2. Contrast (P1)

| ID | Requirement |
|---|---|
| A-10 | Text contrast ≥ **4.5:1**; large text (≥ 18 pt regular or ≥ 14 pt bold) ≥ 3:1, against the real background pixels. |
| A-11 | Interactive component boundaries, icons and the focus ring ≥ **3:1**. |
| A-12 | Text over illustrated backgrounds always sits on a plate or scrim; verify against the worst-case pixel under the text. |
| A-13 | Disabled controls are exempt from AA but kept ≥ 3:1, shown with a dashed border and a reason text. |
| A-14 | (P3) *High contrast* option: flat board background, thicker outlines, no scenery behind the board. |
| A-15 | Status (success, warning, danger, locked, selected, done) always has an icon, a border style or text in addition to any colour. |

The greyscale tokens already measured: see `ui-kit.md` §8.

### A3. Motion and flashing (P1)

| ID | Requirement |
|---|---|
| A-20 | **Reduce motion** toggle in Settings. Default taken from the OS setting if the engine or a plugin can read it (iOS "Reduce Motion", Android animation scale 0), otherwise off. `VERIFY` with `game-developer`. |
| A-21 | With Reduce motion on: no screen shake, no parallax, no looping idle animations, no pulsing nodes or bobbing arrows, no particle bursts (replaced by a single static highlight), no animated map scrolling (jump), popups crossfade in 100 ms, counters change instantly. Tile swap and fall remain (they carry information) at 0.5× duration with no bounce. |
| A-22 | Nothing flashes more than 3 times per second, and no large-area high-contrast flashes, at any time (WCAG 2.3.1). Combo and booster effects are checked against this by `animator` and QA. |
| A-23 | Screen shake is separately avoidable even with Reduce motion off if the animator adds it. |
| A-24 | No time pressure in the core loop: it is turn-based, there are no timed inputs, no auto-dismissing popup carries required information. Toasts (3 s) are for non-critical confirmations only. |

### A4. Text size and content (P1)

| ID | Requirement |
|---|---|
| A-30 | Minimum text size 12 pt anywhere; body 16 pt. |
| A-31 | **Text size** setting: Normal 1.0 · Large 1.25 · Extra large 1.5, plus the OS font scale where readable (`VERIFY`). Layouts wrap and grow at 1.5; HUD numerals cap at 1.3 because their slots are fixed. |
| A-32 | All text is live text (localisable, scalable). No text baked into images, except the logo. |
| A-33 | No all-caps and no letter-spacing for Georgian. Sentence case. |
| A-34 | Georgian strings are longer: every layout is built for +40 % and re-measured with real strings from `cultural-lead`. |
| A-35 | Cultural text is layered: a short line first, a "more" area for the story; paragraphs short; scrollable, never truncated. |
| A-36 | Icons in menus are always paired with text; icon-only controls (pause, gear, close) have an accessible name. |

### A5. Sound and haptics (P1)

| ID | Requirement |
|---|---|
| A-40 | **No information is carried by sound alone.** Every cue has a visual twin: match / cascade (tiles clear), low moves (HUD counter state), booster ready (slot state), goal done (check on chip), win and fail (screens), ad result (inline message), Khinkali regenerated (bar glyph fills), Khinkali lost (bar glyph turns dashed). |
| A-41 | Separate Music and Effects toggles (volume sliders P2). The game respects the OS silent switch and ducks for calls. |
| A-42 | Any narration or voiced text has on-screen text. |
| A-43 | Haptics can be turned off, and carry no information that is not also visible (an invalid swap also shows the tiles sliding back). |

### A6. Input and motor (P1)

| ID | Requirement |
|---|---|
| A-50 | One-handed portrait play: primary actions in the bottom 40 %, nothing important in the top corners. |
| A-51 | Targets ≥ 44 pt (48 recommended), ≥ 8 pt apart. |
| A-52 | **Tap-tap swap** is always available beside drag-swap. No multi-finger gestures, no long press, no path gestures are ever required. |
| A-53 | Anything costly or destructive has a confirm dialog that names the action; booster target mode can be cancelled by Back, by tapping the slot again, or with Cancel. |
| A-54 | (P3) Logical focus order and visible focus for external keyboard, game controller and platform switch access. The focus ring is never hidden. |

### A7. Screen readers and cognition (P2 / P3)

| ID | Requirement |
|---|---|
| A-60 | Menus, popups, buttons, toggles expose name, role and state (selected, disabled **with reason**). Names come from `a11y.*` string keys. Godot 4.5 introduced *experimental*, partial screen-reader support built on AccessKit, and a later Godot snapshot note describes that integration as covering desktop platforms. Mobile (VoiceOver, TalkBack) status `VERIFY` with `game-developer` in a P2 spike. |
| A-61 | **Stated limitation**: the board is not screen-reader playable at launch. It is a spatial puzzle; the M3 **assist switch** (Settings, default on; see `m3-screens.md` §4) only adjusts board generation and does not make the board screen-reader playable. This is written into the store listing's accessibility notes. |
| A-62 | Screen-reader voice for Georgian is not guaranteed on every OS version. `VERIFY` (iOS and Android) before promising ka screen-reader support anywhere. |
| A-63 | Consistent placement (primary bottom, close top right, back top left), no hidden gestures, tutorial replayable (Settings → How to play), plain-words confirmations, kind failure copy, no punishing timers. |
| A-64 | Live announcements (polite) for moves left and goal changes if the engine allows (P3). |

### A8. Test checklist for QA (`qa-tester`)

1. Greyscale and 4 CVD simulations of S07 at 44 pt per tile: every type nameable.
2. Contrast tool on all tokens and on text over art (A-10 – A-12).
3. Text size Extra large and +40 % padded strings on S06, S10, S11, S12, S13 (M4: S14) at 360 × 740: nothing clipped, primary action reachable.
4. Reduce motion on: no looping or pulsing animation anywhere; map jumps instead of scrolls.
5. Mute the device: every cue still has a visible equivalent.
6. Flash analysis (e.g. Harding-style tool) on combo, booster and win effects.
7. One-handed test on the smallest and the largest phone: every primary action reachable with the thumb.
8. (P2/P3) VoiceOver / TalkBack walk through S01, S04, S06, S08, S10, S11, S13.

---

## Part B — Georgian typography and font recommendation

### B1. What Georgian text needs

- **Scripts**: modern Georgian is written in **Mkhedruli** (U+10D0–10FF). **Mtavruli** (the capital-like forms, U+1C90–1CBF, Georgian Extended) was added in Unicode 11 (2018) and is used only for all-caps typography. The W3C Georgian gap analysis notes that font support was uneven (Sylfaen failed its Mtavruli test) and that Blink still did not convert text to Mtavruli for `text-transform: uppercase`. **Decision UX-9: the game never uses all-caps for ka**, so Mtavruli is a nice-to-have, not a blocker. A font that covers it is still preferred, for safety with user-generated strings and future headings.
- **Length**: Georgian is longer than English. Design for +40 % (tokens: `typography.textExpansionBudget`).
- **Vertical metrics**: Mkhedruli has tall ascenders and descenders; use line height ≥ 1.5× for body text and check clipping in the P1 spike.
- **Latin pairing**: a Georgian-only font file normally does not contain the Latin letters. Numerals in the HUD and any Latin text (there is no English UI) need a paired Latin font, matched in x-height and weight.

### B2. Candidates

All three are free to embed in a commercial app under the SIL Open Font License 1.1 (OFL). Verified 2026-12-03 through the upstream repositories and registries listed in the sources.

| | **1. Noto Sans Georgian** (+ Noto Sans for Latin) | **2. Noto Serif Georgian** (+ Noto Serif for Latin) | **3. FiraGO** |
|---|---|---|---|
| Role | **Recommended UI font**: buttons, HUD, lists, body | Optional display / story font: recipe and garment stories, region intro, titles | Alternative single-family UI font |
| Licence | SIL OFL 1.1. OFL.txt: "Copyright 2022 The Noto Project Authors (https://github.com/notofonts/georgian)"; **no Reserved Font Name** | SIL OFL 1.1 per Google Fonts metadata (`OFL`) and Fontsource (OFL-1.1); same Noto project as #1. Its own OFL.txt was not read: `VERIFY` copyright line and absence of a Reserved Font Name | SIL OFL 1.1 (OFL.txt in the repo). Copyright: Carrois Corporate GbR and HERE Europe B.V.; Fira Sans lineage: The Mozilla Foundation, Telefonica S.A. **Caution**: the README legal section names "Fira" as a Reserved Font Name while OFL.txt lists none; treat it as reserved |
| Georgian coverage | Mkhedruli plus the **Georgian Extended block (Mtavruli)**, Georgian Supplement and combining marks. Fontsource: 186 characters, 225 glyphs, 4 Unicode blocks (full U+1C90–1CBF range `VERIFY` with a glyph dump) | Same four blocks listed by Fontsource (186 characters, 225 glyphs) | Georgian added in FiraGO 1.0 (2018). Authors credited: Akaki Razmadze, Anja Meiners. Mtavruli **not confirmed**; version 1.001 is dated March 2018, before Unicode 11 (June 2018), so assume **absent** (`VERIFY`) |
| Weights / axes | Variable font: weight 100–900 and **width 62.5–100**; Google Fonts file version 2.005 | Variable: weight 100–900, width 62.5–100; file version 2.003 | 9 weights (Thin 100 to Black 900), roman and italic; static files; v1.001 |
| Latin | Not in the file, per Fontsource's block list (`VERIFY`). Pair with **Noto Sans** (OFL 1.1, Copyright 2022 The Noto Project Authors, no RFN), same design project | Pair with **Noto Serif** (same Noto project, OFL; `VERIFY` the file) | **Included**: Latin and Georgian are designed together in one family (its selling point) |
| Maintained | Package updated 2026-03-12 | Package updated 2026-03-12 | Latest release in the README changelog: 1.001, March 2018 |
| Pros | Mtavruli covered; width axis is a layout tool (condense a label that does not fit, no truncation); same family for Latin and Georgian; neutral, highly legible at small sizes; easy for the owner to verify | Gives the cultural content a warmer, editorial voice; same engineering path as #1 | Strong personality, Latin and Georgian guaranteed to match; many weights |
| Cons | Neutral look; Latin glyphs come from a second file | Serif is less legible at ≤ 14 pt on phone screens, so use only for large display and short story text | Older; Mtavruli probably missing; Reserved Font Name complicates subsetting or renaming; no width axis |

**Recommendation**

1. **UI font = Noto Sans Georgian for ka + Noto Sans for Latin and numerals**, set up in Godot as one logical font: Noto Sans first, Noto Sans Georgian as the fallback (per-glyph). Weights via a variable font (`FontVariation`). Use the width axis down to about 90 % only as an overflow safeguard, never as the default.
2. **Display / story font (optional, decide with the painter's art bible): Noto Serif Georgian + Noto Serif**, for region intro, recipe stories and garment notes at ≥ 16 pt.
3. **Fallback if the painter wants a more characterful single family: FiraGO**, accepting the Mtavruli gap (fine because the game never uses all-caps) and shipping the font files unmodified.

The painter owns the final look; this recommendation only pins coverage and licence. Anything the painter proposes must pass the checklist in B4.

### B3. Licence compliance (what the OFL asks of us; not legal advice, owner to confirm)

From the OFL text and the OFL FAQ (items 1.4, 1.5, 1.20, 2.6, 5.x):

1. Bundling OFL fonts in a commercial app is allowed, including selling the app. The fonts cannot be sold by themselves.
2. Ship the **copyright notice and the OFL text** for every font used. Plan: keep `OFL.txt` + copyright lines next to the font files in `client/assets/fonts/<family>/`, and show them in-app in **About → Open-source licences** (S23).
3. **Ship the font files unmodified** at first. Subsetting, instancing a variable font, or format conversion that changes the font data counts as a Modified Version (FAQ 2.6). Allowed for the Noto families (no Reserved Font Name), but the result stays under the OFL; for FiraGO it would require renaming because of the "Fira" Reserved Font Name.
4. Do not use the fonts' names or authors to promote the game.
5. Trademarks are separate from the OFL (relevant if "Google Sans" is ever considered).

### B4. P1 font spike (for `game-developer`, half a day)

1. Import the TTFs as `FontFile`; build Noto Sans → Noto Sans Georgian fallback; set `FontVariation` for 400 / 500 / 600 / 700.
2. Render on a real iPhone and a low-end Android phone at 12 / 14 / 16 / 24 / 36 pt: all 33 modern Mkhedruli letters, digits, punctuation, and (as a check, not a need) Mtavruli U+1C90–1CBF. Confirm coverage with a glyph dump.
3. Check mixed strings (Georgian + Latin + digits on one line, e.g. a Georgian label next to a numeral) for baseline and x-height harmony.
4. Check line clipping at line height 1.5; tune `lineHeightMultiplierMin` in `tokens.json`.
5. Check that Basic Latin and digits really are absent from the Georgian file and come from the Latin one (`VERIFY` for A-01 above).
6. Record the size added to the build and the glyph rendering mode (plain vs MSDF) that looks sharpest after stretch scaling.
7. Make sure no string pipeline calls `to_upper()` on ka text.

### B5. Candidates considered and not recommended

| Font | Why not |
|---|---|
| Google Sans | Listed in Google Fonts with a Georgian subset and an OFL 1.1 file (Copyright 2025 The Google Sans Project Authors), but there is a separate `TRADEMARKS.md` (no "Google" branding or implied affiliation), its look is strongly Google-branded, and Georgian glyph coverage including Mtavruli is unverified. Watch list. |
| BPG fonts (BPG-InfoTech) | Released "under the GPL with font exception" (Fedora wiki); older designs; commercial-embedding terms need legal reading. Not needed given OFL options. |
| Sylfaen (Microsoft) | Proprietary system font; failed the W3C Mtavruli test; not licensed for bundling. |
| DejaVu (Georgian from BPG) | Permissive licence but dated look and unverified Mtavruli; no advantage over Noto. |
| Graphik Georgian, Typotheque Georgian families | Commercial, paid licences. Spending needs the owner's OK (rule 7). Worth a quote only if the painter wants a distinctive paid face. |

---

## Sources (accessed 2026-12-03)

- Noto Sans Georgian OFL.txt, METADATA: https://raw.githubusercontent.com/google/fonts/main/ofl/notosansgeorgian/OFL.txt · https://raw.githubusercontent.com/google/fonts/main/ofl/notosansgeorgian/METADATA.pb
- Noto Serif Georgian METADATA: https://raw.githubusercontent.com/google/fonts/main/ofl/notoserifgeorgian/METADATA.pb
- Noto Sans OFL.txt (Latin): https://raw.githubusercontent.com/google/fonts/main/ofl/notosans/OFL.txt
- Noto Georgian upstream: https://github.com/notofonts/georgian
- Fontsource coverage pages: https://fontsource.org/fonts/noto-sans-georgian/about · https://fontsource.org/fonts/noto-serif-georgian/about · https://fontsource.org/fonts/firago/about
- FiraGO: https://github.com/bBoxType/FiraGO · https://raw.githubusercontent.com/bBoxType/FiraGO/master/OFL.txt
- Google Sans: https://raw.githubusercontent.com/google/fonts/main/ofl/googlesans/OFL.txt · https://raw.githubusercontent.com/google/fonts/main/ofl/googlesans/TRADEMARKS.md
- BPG fonts: https://fedoraproject.org/wiki/BPG_fonts
- SIL OFL FAQ: https://openfontlicense.org/ofl-faq/
- W3C Georgian Gap Analysis (Mtavruli, text-transform): https://www.w3.org/TR/geor-gap/
- Godot 4.5 release notes (experimental screen-reader support): https://godotengine.org/releases/4.5/
- Standards: WCAG 2.1 (contrast 1.4.3, non-text contrast 1.4.11, flashing 2.3.1), Apple Human Interface Guidelines (44 pt targets), Material accessibility (48 dp targets), Game Accessibility Guidelines.
