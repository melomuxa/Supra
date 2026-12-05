# Release checklist — v0 (soft-launch release candidate)

Owner: `qa-tester` (runs and records) · Sign-off: Team Lead (release call), owner (content, legal, store accounts)
Version: v0.2, audited 2026-12-05 (end of M3) · Applies from M6 (P4 Soft launch); items starting earlier are noted.
Status: **PLANNED**, nothing here has been run as a release gate yet. Tool names below were audited against the repo on 2026-12-05: the suite command and CI that exist are in `test-strategy.md` section 0; tools that do not exist yet are labelled with the milestone that builds them. The game is Georgian-only (owner, 2026-12-03): gates that said "ka + en" now mean `ka`.

**What "v0" means here:** the first build submitted to the stores for a limited-country soft launch (TestFlight/App Store, Play closed/open testing and limited production). Not a worldwide launch; stricter targets apply before widening.

**How to use:** one copy of this file per release candidate in `docs/qa/runs/rc-<version>/release-checklist.md`; fill Status (`PASS`, `FAIL`, `WAIVED`, `BLOCKED-NEEDS-DEVICE`, `N/A` with reason) and Evidence (path or command output). Any `FAIL` or `BLOCKED` item on a **must** gate means **no-go**. QA never marks an item PASS that it could not test.

**Go / no-go rules**
1. Zero open **S1** and **S2** bugs (`bugs/README.md`).
2. S3 bugs only with a written waiver (id, workaround, owner, target phase) in the sign-off table; none on the first-session path (install to level 10, store, settings).
3. S4 at the Team Lead's discretion.
4. Every **must** gate PASS or WAIVED by the Team Lead (owner for legal/content/store items) with the reason recorded.
5. The artifact under test is the **exact binary** that will be submitted (store test-track build), not a local build.

---

## 1. Process and build integrity (RC-S, RC-P)

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-P-01 | must | RC is a tagged commit; version and build number incremented; changelog written | tag, `git log` |
| RC-P-02 | must | Full regression suite (L0-L5) green on the RC commit; golden replays unchanged or re-blessed with a recorded design decision | GUT summary line from the CI run on the RC commit (`.github/workflows/tests.yml`: GUT + `docs/design/tools/test_rules.py` + golden-replay freshness) plus the latest bot report (`docs/design/tools/bot.py`, GDScript bot PLANNED M4) |
| RC-P-03 | must | Traceability: every R-xxx has at least one passing test; every screen state has a case | the milestone coverage maps `m1-coverage.md`, `m2-coverage.md`, `m3-coverage.md` (and an M4 / M6 update), reviewed by hand; no script |
| RC-S-01 | must | Build uses the pinned Godot version and export templates; reproducible from a clean checkout | pin file, build log |
| RC-S-02 | must | Build is made with the SDK/Xcode currently **required** by the store: App Store Connect minimum SDK ([Apple upcoming requirements](https://developer.apple.com/support/upcoming-requirements/)), Google Play target API level (36 for new apps/updates since 2026-08-31, [Google](https://support.google.com/googleplay/android-developer/answer/11926878)); check both pages on the day of release | `bundletool dump manifest` (targetSdkVersion), Xcode build settings |
| RC-S-03 | must | Android: AAB (not APK), Play App Signing enrolled; **16 KB memory-page-size compliance** of all native libs ([Godot forum on the Play policy](https://forum.godotengine.org/t/godot-and-google-play-policy-warning-about-16-kb-memory-page-size/120934)) | Play Console warnings clear; alignment check on the AAB (**tool UNVERIFIED**, e.g. Google's `check_elf_alignment` script) |
| RC-S-04 | must | Android manifest and iOS Info.plist list **only** permissions and usage strings actually used; no leftover export defaults | manifest/plist diff |
| RC-S-05 | must | Crash reporter active in release build; a **deliberate test crash** on RC shows up symbolicated (dSYM / native symbols uploaded) | dashboard screenshot |
| RC-S-06 | must | `release` preset has **no QA hooks**: QA menu, seed override, clock injection, cheats, debug overlay unreachable; `qa` feature tag absent | smoke on release artifact; `OS.has_feature("qa")` false |
| RC-S-07 | must | Exported package contains no test addons (`addons/gut`), no `res://tests/`, no test replays, no `*.import` of dev-only assets, no `PLACEHOLDER_*` file | PCK/APK file listing (e.g. a PCK explorer tool, **verify tool**) |
| RC-S-08 | must | No secrets in the repo or package: no private keys, service tokens, signing credentials; only publishable client keys | secret scan output |
| RC-S-09 | must | App update path: install previous build, play, update to RC in place (TestFlight / Play update): progress intact, schema migration ok | device run |

## 2. Functional (RC-F)

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-F-01 | must | 100% of must-priority test cases pass; >= 95% of all cases pass; each failure has a bug, and S3 waiver where applicable | test-case run report |
| RC-F-02 | must | All levels shipped in v0 pass bot validation: **0** unwinnable, **0** soft-lock, **0** no-start-move; pass rates within designer band or waived by `game-designer` | `reports/bots-*.md` |
| RC-F-03 | must | First-time-user flow (install, tutorial, first 10 levels, first collectible, settings) completes on every Tier 1 device without S1/S2 | run-sheets |
| RC-F-04 | must | Whole game playable offline: airplane mode from install-time asset bundle to last level; no blocking dialogs or infinite spinners | device run |
| RC-F-05 | must | Save/load: all shipped schema fixtures migrate; corruption and kill-during-save tests pass (100 iterations on A1 and I1) | L5 report, run-sheets |
| RC-F-06 | must | Cloud save/sync (if shipped): convergence, idempotency, new-device restore, conflict cases pass against staging | sync suite report |
| RC-F-07 | must | `interruption-tests.md`: all **M** (milestone) cases pass on every Tier 1 device and all **R** (release-candidate) cases pass on at least A1, I1, A4, I4; **X** cases run as time allows and failures are triaged | run-sheets |
| RC-F-08 | must | Economy simulation shows no offline soft-lock and no exploit via clock change, reinstall or restore | economy sim report, INT-F cases |
| RC-F-09 | must | Collection / dress-up screens show every item unlocked in the shipped regions, with correct state (locked, unlocked, new) | manual pass |
| RC-F-10 | should | Force-update / minimum-version screen works (old build against new backend) | staging test |
| RC-F-11 | must | Deterministic replay set identical on desktop, iOS and Android arm64 (on-device self-test) | `qa_report.json` from devices |

## 3. Performance (RC-X) — targets from `test-strategy.md` section 9

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-X-01 | must | Low tier (A1, I1): >= 30 fps sustained, p95 frame <= 33.3 ms, p99 <= 50 ms, 0 hitches > 100 ms in a 5-min heaviest-level session | perf CSV, `dumpsys gfxinfo` |
| RC-X-02 | must | Mid/high tier: 60 fps, p95 <= 16.7 ms (tolerate 18), p99 <= 25 ms | perf CSV |
| RC-X-03 | must | Cold start <= 4.0 s (low) / 2.5 s (mid); resume <= 1.5 s; Play-to-board <= 1.5 s (low) | median of 5 runs |
| RC-X-04 | must | Peak memory <= 350 MB (low), 500 MB (mid); growth <= 20 MB or 5% across a 30-min soak and 200 level start/quit cycles | meminfo / Xcode |
| RC-X-05 | must | 60-minute soak on A1, I1, A3, I4: no crash, no thermal `serious`, battery <= 10% per 30 min | run-sheets |
| RC-X-06 | should | Download size <= 100 MB (hard <= 150 MB); within store limits at the time | AAB/IPA analysis |
| RC-X-07 | must | Targets measured on the `qa` export with **release templates**, never debug | build config in run-sheet |

## 4. Stability and crash-free target (RC-S continued)

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-S-10 | must | Beta cohort (TestFlight + Play closed testing, >= 30 distinct testers/devices, >= 1 000 sessions, last 14 days): **crash-free sessions >= 99.5%, crash-free users >= 99.0%**, ANR rate <= 0.2% | crash dashboard, Android vitals, Xcode Organizer |
| RC-S-11 | must | No crash on launch or first-session path on any Tier 1 device; no S1 crash with >= 2 occurrences unfixed | dashboard |
| RC-S-12 | must | Stays below Google's Android vitals "bad behaviour" thresholds (about 1.09% crash, 0.47% ANR overall, and per-device-model limits; **UNVERIFIED, check Play Console help**) | Android vitals |
| RC-S-13 | should (live) | Widening beyond soft-launch countries requires the same targets on live data for 14 days | live dashboards |

## 5. Localization — Georgian only (RC-L)

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-L-01 | must | **Glyph coverage:** every code point in every `ka` string exists in the bundled fonts, all weights (including U+20BE lari sign if prices are shown) | `client/tests/unit/test_data.gd::test_fonts_cover_all_georgian_ui_text` (BUILT, partial); full `client/tests/tools/glyph_coverage.py` PLANNED M5 |
| RC-L-02 | must | **No overflow or truncation:** layout audit at all matrix viewports in `ka` (BUILT for the M3 screens: `client/tests/qa/test_qa_m3_ui.gd`; string gallery and pseudo-locale PLANNED M5); 0 clipped/overlapping texts; minimum text size per UX tokens on I2 (smallest screen) | gallery report plus device spot checks on A1, I2 |
| RC-L-03 | must | placeholder names intact, no raw keys visible, no Latin letters in player text (BUILT: `test_qa_m3_ui.gd`); key-parity validator PLANNED M4 | test output |
| RC-L-04 | must | Terms (dishes, garments, places) match the glossary in `docs/content/` | diff report |
| RC-L-05 | must | The game starts in Georgian whatever the OS language is, and there is no language switch (INT-G04, INT-G05) | run-sheets |
| RC-L-06 | must | Store listings (title, description, what's new, screenshots) exist and match the build (languages: owner decision, see `test-strategy.md` section 17; `ka` at minimum) | listing review |
| RC-L-07 | should | Currency/price rendering for GEL and other store currencies correct in `ka` | sandbox purchase screens |

## 6. Accessibility (RC-A)

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-A-01 | must | Colour-blind tile readability: every tile pair distinguishable under protanopia, deuteranopia, tritanopia and greyscale; boosters and obstacles likewise | simulation report plus manual review |
| RC-A-02 | must | Contrast: text >= 4.5:1 (3:1 large text and UI components), WCAG 2.1 AA; checked from tokens and sampled from screenshots | script output |
| RC-A-03 | must | Touch targets >= 44x44 pt (iOS) / 48x48 dp (Android) | gallery check |
| RC-A-04 | must | Reduce-motion setting removes shake, flashes, and heavy particle bursts; game fully playable | manual |
| RC-A-05 | must | No more than 3 flashes per second, no large saturated red flashes (WCAG 2.3.1) in worst cascades and boosters | video analysis |
| RC-A-06 | should | Menus/settings/store usable with VoiceOver and TalkBack (scope per P2 spike) | device run |
| RC-A-07 | must | Sound is never the only carrier of meaning; silent switch and OS mute respected | device run |

## 7. Store compliance

### 7.1 Apple (RC-AP)
| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-AP-01 | must | **App Privacy details ("privacy nutrition label")** in App Store Connect match actual data collection (analytics, crash data, identifiers, purchases), including third-party SDKs | form export vs. data-flow inventory |
| RC-AP-02 | must | **Privacy manifest** (`PrivacyInfo.xcprivacy`) present for the app and for each bundled third-party SDK, required-reason APIs declared; confirm what the Godot iOS export includes (**UNVERIFIED**) | App Store Connect upload warnings |
| RC-AP-03 | must | Privacy policy URL live and consistent with the label; support URL live | URL check |
| RC-AP-04 | must | **Age rating questionnaire** completed with the current Apple questionnaire (new 13+/16+/18+ system, responses required since 2026-01-31; further 2026 updates including social-media questions: [Apple](https://developer.apple.com/support/upcoming-requirements/requirement-20260131a), later dated deadlines **UNVERIFIED, check App Store Connect**). Answers must be consistent with content: e.g. **wine (qvevri) tiles = alcohol references**; any randomised paid rewards | questionnaire export |
| RC-AP-05 | must | **Restore Purchases** button reachable and working for non-consumables / subscriptions (Guideline 3.1.1) | device run, sandbox |
| RC-AP-06 | must | **Account deletion** in-app if accounts can be created (Guideline 5.1.1(v)); deletes cloud data; Sign in with Apple or an equivalent privacy-focused login offered if third-party sign-in exists (Guideline 4.8) | device run |
| RC-AP-07 | must | App Tracking Transparency prompt only if tracking, with correct purpose string; no tracking before consent | device run |
| RC-AP-08 | must | Export compliance (encryption) answer set; digital goods use Apple IAP only (3.1.1); odds disclosed for any random paid reward | submission form |
| RC-AP-09 | must | Screenshots in required sizes (iPhone; iPad only if iPad supported), in ka and en; no UI or content absent from the build; demo account provided if sign-in exists | listing review |
| RC-AP-10 | must | TestFlight external beta review passed; App Review notes written | TestFlight status |

### 7.2 Google Play (RC-GP)
| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-GP-01 | must | **Data safety form** matches actual collection, sharing and security practices, including third-party SDKs; data deletion question answered | form export vs. data-flow inventory |
| RC-GP-02 | must | **Account deletion** if accounts exist: in-app path **and** a web link resource entered in Play Console ([Google policy](https://support.google.com/googleplay/android-developer/answer/13327111)) | device run, URL check |
| RC-GP-03 | must | **Content rating** (IARC questionnaire) completed, consistent with content (wine tiles, any paid randomised rewards) | certificate |
| RC-GP-04 | must | Ads declaration, target audience and Families policy answers consistent with the audience decision (open question 3 in the strategy) | Play Console |
| RC-GP-05 | must | Play Billing Library version meets the current minimum; products active; license-tester purchase passes from the internal test track | Play Console, run-sheet |
| RC-GP-06 | must | **New personal developer accounts:** closed test with >= 12 opted-in testers for 14 days before production access ([Google](https://support.google.com/googleplay/android-developer/answer/14151465)); organisation accounts differ. Start early; schedule risk | Play Console |
| RC-GP-07 | must | Pre-launch report reviewed: no crashes, no major accessibility or compatibility findings left unexplained | Play Console report |
| RC-GP-08 | must | Store listing in ka and en, graphics, feature graphic, icon, screenshots (phone, 7"/10" tablet if supported) | listing review |
| RC-GP-09 | must | Privacy policy URL consistent with the Data safety form | URL check |

## 8. Money: IAP and ads (RC-M) — S1 by default

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-M-01 | must | Every product type passes the scenarios in `test-strategy.md` 13.1 on both stores: success, cancel, decline, pending, already owned, network loss, kill mid-purchase (credited exactly once), restore, refund/revocation | sandbox/license-tester run |
| RC-M-02 | must | No double credit, no lost purchase, in 100 repeated purchase-interrupt cycles on A1 and I1 | run-sheets |
| RC-M-03 | must | Server-side verification rejects forged and replayed receipts; entitlement survives reinstall | staging scripts |
| RC-M-04 | must | Price shown equals store-localised price; GEL and a second currency displayed correctly | screenshots |
| RC-M-05 | must | Ads (if any): test units only in QA builds; no live-ad taps in testing; consent flow (EEA) and ATT per RC-AP-07; reward exactly once; no-fill/offline handled | device run |
| RC-M-06 | must | No purchase possible while offline or in a loading state that could double-submit; parental restrictions respected | device run |

## 9. Privacy and security (RC-PR)

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-PR-01 | must | Data-flow inventory (what is collected, where it goes, retention) exists and matches both store forms and the privacy policy | inventory document |
| RC-PR-02 | must | Analytics events carry no personal data beyond what is declared; identifiers resettable | event schema review |
| RC-PR-03 | must | All traffic HTTPS with certificate validation; a proxy with an untrusted certificate is refused | proxy test |
| RC-PR-04 | must | Account deletion removes cloud and local data and invalidates tokens; verified against the backend, not only the UI | staging test |
| RC-PR-05 | should | Audience-specific rules honoured (children/COPPA, GDPR in EU countries, local law in Georgia: owner/legal review; **not assessed by QA**) | owner sign-off |
| RC-PR-06 | must | No debug endpoints or test accounts enabled in production backend | backend config review |

## 10. Legal: licences for fonts, music, art, code (RC-LG)

Every shipped asset has a row in a **licence register** (PLANNED M6: `docs/legal/asset-licences.md` does not exist yet; the Team Lead assigns an owner, QA audits it; fonts Noto Sans Georgian / Noto Sans are SIL OFL, `client/assets/fonts/`). Columns:

| Asset (path) | Type (font/music/sfx/art/code) | Author / source URL | Licence (SPDX or contract) | Commercial use OK | Modification OK | Attribution text required | Proof (file/receipt) | Verified by / date |
|---|---|---|---|---|---|---|---|---|

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-LG-01 | must | 100% of fonts in the register with embeddable, commercial-use licences (e.g. SIL OFL for Noto-family Georgian fonts); OFL notice and licence text shipped; no font of unclear licence. Several widely circulated Georgian font families have restrictive or unclear terms: treat as **UNVERIFIED** until checked per file | register audit |
| RC-LG-02 | must | 100% of music and SFX have a licence or composer/performer agreement covering commercial store distribution in all launch countries; no samples of unknown origin; Content ID / rights-claim risk assessed | register audit, agreements |
| RC-LG-03 | must | 100% of art (tiles, backgrounds, garments, icons, store art) has author and licence; references used by the painter are not copied; **provenance of any generated assets** recorded with the tool's commercial-use terms (legal status is the owner's decision, **not assessed by QA**) | register audit |
| RC-LG-04 | must | In-app **Licences/Credits** screen includes Godot's MIT licence text and third-party notices (via `Engine.get_license_text()`, `get_license_info()`, `get_copyright_info()`; verify API names for the pinned version), all required attributions, fonts' OFL notices | screenshot, diff vs register |
| RC-LG-05 | must | No third-party brand, logo or trademark in art or strings (real product or winery brand names); app name cleared for use and unique on both stores (working title is a placeholder) | owner/legal sign-off |
| RC-LG-06 | must | Terms of Service and Privacy Policy published; linked in app and listings | URL check |
| RC-LG-07 | must | Test-only addons and dev tools are licence-compatible and excluded from the package (RC-S-07) | package listing |

## 11. Content and culture (RC-C)

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-C-01 | must | `cultural-lead` sign-off on all shipped regions, dishes, garments, ornaments, names | sign-off record |
| RC-C-02 | must | **Native-speaker review by the owner** of all ka strings and store listing text | owner sign-off |
| RC-C-03 | must | **Zero** `UNVERIFIED` markers in shipped content or strings (CLAUDE.md rule 4) | scan output |
| RC-C-04 | must | **Zero** `PLACEHOLDER_`-prefixed assets in the release build (CLAUDE.md rule 5) | scan output |
| RC-C-05 | must | Maps show Georgia within its internationally recognised borders, including Abkhazia and the Tskhinvali region (CLAUDE.md rule 8) | visual check of every map/region screen and store art |
| RC-C-06 | must | Alcohol (qvevri wine) depiction consistent with the age rating answers; no cultural stereotypes flagged by cultural lead | rating forms, review |

## 12. Release operations (RC-O)

| ID | Gate | Pass criterion | Evidence |
|---|---|---|---|
| RC-O-01 | must | Rollout plan: Apple phased release / Play staged rollout; rollback or halt procedure written | plan |
| RC-O-02 | must | Monitoring in place: crash dashboard, backend health, IAP validation errors, sync error rate; owner named | dashboard links |
| RC-O-03 | must | Support contact in store listing and in-app; process to handle refunds and deletion requests | listing, doc |
| RC-O-04 | should | Remote kill-switch or config for risky features (ads, IAP) without an app update | backend check |
| RC-O-05 | must | Store accounts, signing keys and certificates held by the owner; no spending without owner approval (rule 7) | owner confirmation |

## 13. Sign-off

| Role | Name | Decision | Date | Waivers (bug id / gate id, reason, target phase) |
|---|---|---|---|---|
| QA | `qa-tester` | | | |
| Team Lead | | | | |
| Owner (content, legal, store) | | | | |
