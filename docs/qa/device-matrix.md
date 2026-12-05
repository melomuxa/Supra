# Device matrix — proposed (v0.1, 2026-12-03; audited 2026-12-05)

Owner: `qa-tester`. Status: **PLANNED proposal**, audited 2026-12-05 (end of M3) for stale references. No physical device from this matrix has been run yet; what exists is headless layout audits at 6 synthetic viewport / text-size / notch combinations (`client/tests/qa/test_qa_m3_ui.gd`), the `SafeArea` helper (`client/src/services/safe_area.gd`, tested in `client/tests/unit/test_ui_safe_area.gd`) and iOS Simulator runs by the Team Lead; the owner's first phone run is `m3-device-runsheet.md` (M3), the full matrix applies from M5-M6. Proposal for Team Lead and owner. Companion to `test-strategy.md` (sections 3, 9, 10, 11) and `interruption-tests.md`.

**Honesty notes**
- Agents cannot operate physical devices (CLAUDE.md). Every row marked **PHYS** is `BLOCKED-NEEDS-DEVICE` until the owner or a tester runs it and reports back through a run-sheet (`docs/qa/runs/YYYY-MM-DD-<build>-<device>.md`).
- Device specs below are from memory and must be checked before purchase. Market-share assumptions for Georgia are **UNVERIFIED**; the first real data comes from Play Console / App Store Connect during soft launch (P4). Until then the matrix is built from global spread and the role brief (low-end ~3 GB Android, mid-range Android, older and current iPhone, tablet, notch/safe-area devices).
- Buying devices or using a paid device farm needs the owner's OK (CLAUDE.md rule 7). Devices flagged "second-hand OK" are cheap; none of this is a recommendation to buy new flagships.

## 1. Platform floor and ceiling (proposal, owner/developer decide)

| | Floor | Ceiling to test |
|---|---|---|
| iOS | **iOS 16** (covers iPhone 8 / X and later; oldest hardware still sold second-hand in volume) | latest iOS 26.x (iOS 27 beta on one device at P4 for forward-compat) |
| Android | **Android 9 (API 28)** (proposal; check Play Console reach before fixing) | Android 16 (API 36, the Play target API for new apps/updates since 2026-08-31, [Google policy](https://support.google.com/googleplay/android-developer/answer/11926878)); Android 17 emulator when available |

Store build requirements to remember at P4 (verify at release time): App Store Connect minimum SDK/Xcode per [Apple upcoming requirements](https://developer.apple.com/support/upcoming-requirements/) (26 SDK from 2026-04-28; later pages mention 27, **UNVERIFIED**); Google Play target API 36 ([Android developers](https://developer.android.com/google/play/requirements/target-sdk)).

## 2. Physical device set

### Tier 1 — the "smoke on every milestone" set (9 devices; minimum 6 before P2 exit, see below the table)

| ID | Device | OS to test | RAM | Screen / aspect | Cutout | Why it is in the set |
|---|---|---|---|---|---|---|
| **A1** | **Xiaomi Redmi 12C 3 GB** (or equivalent: Galaxy A04e/A05 3-4 GB, MediaTek Helio G85/P35 class) | Android 12-13 (Xiaomi skin) | 3 GB | 6.7" 720x1650, ~20:9 | waterdrop notch | The "low-end ~3 GB" slot. Mali-G52 / PowerVR-class GPU (driver quirks), slow storage, **aggressive background killing** (stress for save/resume and `interruption-tests.md` INT-A), 60 Hz. Second-hand OK. |
| **A2** | **Samsung Galaxy A15 4 GB** (or A16) | Android 14-15 (One UI) | 4 GB | 6.5" 1080x2340, ~19.5:9, 90 Hz | U-notch | Most common budget Samsung class; mid-low GPU, 90 Hz refresh path |
| **A3** | **Samsung Galaxy A35 / A36 5G 6-8 GB** | Android 15-16 | 6-8 GB | 6.6" 1080x2340, 120 Hz | punch-hole | Mid-range volume phone, high refresh, One UI behaviours (battery optimisation, gesture nav) |
| **A4** | **Google Pixel 8a or 9a** | latest stable (Android 16, 17 when out) | 8 GB | 6.1" 1080x2400, ~20:9, 120 Hz | punch-hole | Clean AOSP behaviour, edge-to-edge enforcement, predictive back, first to get new OS; tests the target-API behaviour changes |
| **I1** | **iPhone X** (or iPhone 8 if the floor stays iOS 16) | iOS 16.7.x (final for this hardware) | 3 GB (8: 2 GB) | 5.8" 1125x2436 (375x812 pt) | **first notch** | Oldest supported hardware and OS; lowest RAM on iOS; jetsam pressure; second-hand OK |
| **I2** | **iPhone SE (3rd gen)** | iOS 26.x | 4 GB | 4.7" 750x1334 (375x667 pt), **16:9** | none, **home button** | Smallest viewport, no safe-area insets, old 16:9 aspect: worst case for layout and text overflow (ka text is wide) |
| **I3** | **iPhone 13** (or 12/14) | iOS 18-26 | 4 GB | 6.1" 1170x2532 (390x844 pt), 60 Hz | notch | Mainstream baseline |
| **I4** | **iPhone 17** (or 16/16 Pro) | iOS 26.x | 8 GB | 6.3" 1206x2622 (402x874 pt), 120 Hz | **Dynamic Island** | Current hardware, ProMotion, Dynamic Island insets |
| **T1** | **iPad (10th gen)** | iOS 26.x | 4 GB | 10.9" 1640x2360 (820x1180 pt), ~1.44:1 | none | "A tablet": near-4:3 aspect, windowing (Slide Over/Split View if not opted out), iPhone-layout-on-iPad if not universal |

The minimum of 6 needed before P2 exit is **A1, A3, A4, I1, I2, I4** (low, mid, clean Android; oldest, smallest, current iPhone). A2, I3 and T1 follow before P4. If iPad is not a supported target at v0, T1 reduces to "runs letterboxed/compat mode, not broken" (decision pending, open question 8 in the strategy).

### Tier 2 — before P4 RC (borrow, second-hand, or device farm)

| ID | Device | Why |
|---|---|---|
| A5 | Samsung Galaxy S24 / S25 (12 GB, 120 Hz, punch-hole, Android 15-16) | High-end Android, large heap, variable refresh |
| A6 | Samsung Galaxy Tab A9+ (4 GB, 11", 16:10) or Tab S9 FE | Android tablet: split-screen/multi-window, resizable activity, wide layout |
| A7 | Any Android 9-10 phone (e.g. Galaxy A10/A20, 2-3 GB) | Proves the API floor on real hardware, if the floor stays 9 |
| A8 | A phone **without Google Play Services** (e.g. Huawei) | IAP/ads/sign-in must degrade gracefully, no crash at launch (store not supported at v0) |
| A9 | Foldable (Galaxy Z Flip/Fold) | Aspect changes at runtime, cover screen ~2.5:1 and inner screen near-square; emulator is enough at v0 unless foldables are a target |
| I5 | iPhone 17 Pro Max / Plus-size (6.9") | Largest phone: reachability, large layouts |
| I6 | iPhone 11 or XR (oldest on iOS 26 / 18) | Covers iOS 26 on oldest supported hardware |

### Tier 3 — cloud device farm (optional, **needs owner OK; may need a Google/Firebase or other account**)
Use for **crash/launch smoke and screenshot sweeps** on 20-40 extra Android models and a few iPhones, not for performance (shared devices) and not for interruptions (cannot be driven realistically). Options to evaluate: Firebase Test Lab (free daily quota on the Spark plan, **check current limits**; has Robo and Game Loop tests), the Play Console pre-launch report (free with each uploaded track build), AWS Device Farm and BrowserStack (paid).

## 3. RAM tiers

| Tier | Devices | What it protects |
|---|---|---|
| **Low (2-3 GB)** | A1, I1 (iPhone X 3 GB; iPhone 8 2 GB if kept), A7 | Peak memory budget <= 350 MB; OS killing the backgrounded game; texture memory per region; load times |
| **Mid (4-6 GB)** | A2, A3, I2, I3, T1, A6 | Typical user; most perf numbers are locked here |
| **High (8+ GB)** | A4, I4, I5, A5 | Headroom, 120 Hz paths, forward OS |

## 4. Screen aspect, cutout and safe-area coverage

| Aspect / shape | Covered by (physical) | Also tested as synthetic viewport (editor or `--resolution`, plus QA safe-area override) |
|---|---|---|
| 16:9 (1.78), no insets | I2 | 720x1280, 750x1334, 1080x1920 |
| ~19.5:9 (2.16), top notch + home indicator | I1, I3, A2, A3 | 1125x2436, 1170x2532, 1080x2340 |
| ~20:9 (2.2-2.3), waterdrop/punch-hole | A1, A4 | 720x1650, 1080x2400 |
| Dynamic Island (large top inset), ProMotion | I4 | 1206x2622, 1320x2868 |
| ~4:3 / 16:10 tablet | T1, A6 | 1640x2360, 1200x1920 |
| Extremes (emulator only) | A9 / foldable AVD | 904x2316 (cover screen, ~2.5:1), 1840x2208 (inner, near-square), small windowed (split-screen) |

How safe areas are tested: the game reads `DisplayServer.get_display_safe_area()` through a `SafeArea` provider; the screenshot mode can override the notch on desktop (BUILT: `godot --path client -- --screenshots=<dir> --notch=59,34`; bug 018 fixed); a QA-menu inset override is PLANNED M5 with the `qa` export preset, so notch layouts are checked on every commit without a device, and **confirmed** on I1, I3, I4, A1, A4 (notch, island, waterdrop, punch-hole) and landscape-lock behaviour on tablets. The home indicator and Android gesture-navigation bars must not overlap booster bars; swipes at screen edges must not trigger OS gestures (INT-H).

## 5. What simulators/emulators cover and what needs hardware

| Area | iOS Simulator / Android emulator | Physical device required |
|---|---|---|
| Install, launch, first-run, Georgian text, menu navigation, functional passes | Yes | Confirm on T1 set |
| Layout at many resolutions, aspect ratios, orientation lock, split-screen, foldable posture | **Yes (primary method)** | Confirm notch/island/waterdrop on real panels |
| Safe-area values | Partly (simulators report device-specific insets; emulators have cutout overlays) | Yes, for real cutout rendering |
| Localization rendering, glyphs, overflow | Yes (rendering on desktop/sim) | Spot check on low-end device (font rasterisation, small text legibility) |
| Interruptions: background/foreground, kill, memory warning, locale change, time/zone change, airplane mode | Mostly yes (`xcrun simctl`, `adb shell`, emulator extended controls: network, battery, location, phone call) | **Real incoming calls, Siri/Assistant, notification shade, OEM task killers (Xiaomi), battery saver / Low Power Mode, thermals** |
| Performance (frame time, memory, thermals, battery, GPU driver behaviour, load time) | **No** (host CPU/GPU, not representative) | **Yes, always** |
| Touch feel, edge gestures, multi-touch, latency | No | Yes |
| Audio (silent switch, routes, interruptions by calls/other apps) | Limited | Yes |
| IAP | StoreKit testing in Xcode works in the Simulator; Android needs a Play-installed build on a device or an emulator image **with Play Store** and a license tester account | Final sandbox / license-tester passes on device |
| Network faults for ads and (if un-parked) cloud save / sync | Yes (shaped network profiles, proxy) | Spot check on cellular and real captive portal. Cloud save is PARKED (the deleted ADR-001 draft (git history)); only the ad / offline rows apply in M5 |
| Crash reporting symbolication, release-build behaviour | Partly | Yes: final RC artifact from the stores' test tracks on devices |
| 16 KB page size, target API, AAB checks | Static checks on the AAB; emulator image with 16 KB pages exists (**verify availability**) | Pixel 8a/9a class device with 16 KB option (**verify**) |

Simulators/emulators in the plan: iOS Simulator with iPhone SE (3rd gen), iPhone 13, iPhone 17, iPhone 17 Pro Max, iPad (10th gen), iPad Pro 13"; Android Studio AVDs (arm64 images, Google APIs and Play Store variants) for API 28, 29, 30, 33, 34, 35, 36 on Pixel-class profiles, a small 5" 16:9 profile, Pixel Tablet, Pixel Fold. Simulator slices and renderer support (Vulkan vs Compatibility) depend on the Godot version and renderer chosen; spike in P2 (**UNVERIFIED**).

## 6. Cadence and run protocol

| When | Devices | Content |
|---|---|---|
| Every commit | none (headless) | L0-L5 |
| Weekly build (P2+) | one simulator and one emulator, rotating | smoke: install, first level, win, lose, background/foreground |
| Milestone build (end of each P2/P3 batch) | **Tier 1 set** | smoke + on-device self-test (`qa` build): replay-hash check, 5-min perf capture, memory after 10-min soak, interruption subset (INT-A, INT-B, INT-E) |
| Release candidate (P4) | Tier 1 + Tier 2, Tier 3 sweep | full `release-checklist.md`, full `interruption-tests.md`, 60-min soak on A1/I1/A3/I4 |

Run protocol: QA publishes a one-page run-sheet per device (checklist + where to read `user://qa_report.json` and how to pull logs: Xcode, Devices and Simulators, Download Container; `adb pull`). The tester returns the report file, screenshots/video and notes; QA records results and files bugs. A device is "covered" for a build only when its run-sheet is returned.
