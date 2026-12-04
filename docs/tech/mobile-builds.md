# Mobile builds — iOS Simulator (working) and Android (not set up yet)

Written by the Team Lead, 2026-12-04. One Godot project, one GDScript code base: **there is no separate Android or iOS code.** Only the export preset, the signing and the test device differ.

## iOS Simulator — works (verified 2026-12-04, iPhone 18 Pro, iOS 27.2)

### One-time setup (already done on the owner's Mac)
| Step | Detail |
|---|---|
| Xcode 27.2 + iOS 27.2 simulator runtime | owner action T2 ✅ |
| Godot export templates 4.7.2 | `~/Library/Application Support/Godot/export_templates/4.7.2.stable/` (from the official godot-builds release, 1.28 GB) |
| **arm64 simulator template** | **The official 4.7.2 iOS template has only an Intel (x86_64) simulator slice, and the iOS 27 simulator refuses to install Intel apps** ("needs to be updated by the developer"). We compile the arm64 simulator library ourselves, once, and put it in a custom template zip next to the official one (the official files stay untouched). |

Build the arm64 simulator library (about 2.5 min on 10 cores). The source is the official `godot-4.7.2-stable.tar.xz`; scons comes from a throwaway virtualenv (`python3 -m venv v && v/bin/pip install scons`):

```
scons -j10 platform=ios target=template_debug arch=arm64 simulator=yes disable_3d=yes
```

`disable_3d=yes` only to build faster (the game is 2D). Then make `build/ios-template/ios-sim-arm64.zip`: copy the official `ios.zip`, and in `libgodot.ios.debug.xcframework/ios-arm64_x86_64-simulator/libgodot.a` (and the same for `libgodot_camera`) replace the file with `lipo -create <new arm64 .a> <old x86_64 .a>`. The `build/` folder is git-ignored, so each machine builds it once.

**Renderer on the simulator.** Godot's iOS simulator template has neither Metal nor Vulkan; only OpenGL ES. The preset "iOS Simulator" sets the custom feature tag `ios_simulator`, and `client/project.godot` has `renderer/rendering_method.ios_simulator="gl_compatibility"`. Phones keep the `mobile` renderer. Always check a real iPhone for performance and rendering later (M5).

### Each run
```
godot --headless --path client --export-debug "iOS Simulator" ../build/ios-sim/supra.xcodeproj
xcodebuild -project build/ios-sim/supra.xcodeproj -scheme supra -configuration Debug \
  -destination "platform=iOS Simulator,id=<simulator UDID>" -derivedDataPath build/ios-derived \
  CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" build
xcrun simctl install <UDID> build/ios-derived/Build/Products/Debug-iphonesimulator/supra.app
xcrun simctl launch <UDID> ge.supra.dev
```
Presets live in `client/export_presets.cfg`: **iOS** (device, official template) and **iOS Simulator** (custom template). Bundle id `ge.supra.dev` and team id `0000000000` are **placeholders** — the real ones are an owner decision before TestFlight (needs a paid Apple Developer account, owner OK). The app icon is `client/assets/PLACEHOLDER_app_icon.png`.

Debug prints: `print()` goes to the unified log, not the console. Read it with
`xcrun simctl spawn <UDID> log show --last 3m --info --debug --predicate 'process == "supra"'`.

### What the first simulator run found
- **Real bug (fixed): touches never reached the board.** `Main` and `GameScreen` are full-screen `Control`s with Godot's default mouse filter (Stop). On a touch screen the GUI takes every `InputEventScreenTouch` before `BoardView._unhandled_input` sees it, so no swipe or tap on the board did anything. With a mouse on the Mac it was invisible. Fix: `mouse_filter = IGNORE` on both roots. After the fix a swipe scores (120 points, moves 25→24, cascade plays) and the 99 GUT tests still pass.
- Georgian text renders correctly (Noto Sans Georgian), safe area/dynamic island respected on the list and game screens.
- Not checked yet: pause/win/lose popups on touch, other screen sizes (iPhone SE class, iPad), frame rate (the simulator's GL is not representative), real-device touch size (QA, 41–42 pt tiles).

## Android — answer to "how do we test it, do we need different code?"

**Same code.** What differs:

| Topic | What to do |
|---|---|
| Export | An "Android" preset in `export_presets.cfg`. The templates are already unpacked (`android_debug.apk`, `android_release.apk`, `android_source.zip` in the same templates folder) — nothing more to download from Godot. |
| Tools needed (none installed today) | **JDK 17**, **Android SDK** (command-line tools, platform-tools, build-tools and platform that Godot 4.7 names in Editor Settings → Export → Android), and a **debug keystore** (made once with `keytool`, free, never committed). Android Studio gives the SDK + emulator in one install (free, large download — owner OK needed). |
| Test device | **Emulator** from Android Studio's Device Manager: use an **arm64** image on this Apple-silicon Mac, API 28 (Android 9 = our minimum, owner Q6) and one recent API. Real phone: enable USB debugging, `adb install`. |
| Run | `godot --headless --path client --export-debug "Android" ../build/android/supra.apk`, then `adb install -r` and `adb shell am start`. |
| Renderer | Phones: `mobile` (Vulkan). Emulators have weak Vulkan, so use the same trick as iOS: a custom feature tag and `renderer/rendering_method.<tag>="gl_compatibility"` for the emulator preset. |
| Touch | The touch fix above applies to Android too (same Controls). |
| Android-only items to build in M3–M5 | Back button (pause / back, not quit), safe area for notches and gesture bars, keeping the screen awake, `POST_NOTIFICATIONS` only if we add notifications, and the AdMob plugin (a separate Android plugin from the iOS one, spike planned in M3). |
| Signing / Play Store | Release keystore + Play Console (paid, owner), later. Not needed for testing. |

Cheapest path to see it on Android: install Android Studio (SDK + emulator), I add the preset and run it exactly like the simulator. Until then Android is **not tested**.
