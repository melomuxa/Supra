# Ads spike: rewarded video (AdMob) in Godot 4.x

Backend developer, research only, 2026-12-05. Nothing was downloaded, installed or signed up. Web search only (page fetching was not available, so release dates and exact version support are **UNCONFIRMED** unless stated; re-check each GitHub releases page before M5).

## Candidates

| Option | Godot support | Rewarded + UMP | Workflow | Maintenance / licence / issues |
|---|---|---|---|---|
| **A. Poing Studios godot-admob-plugin** (Android + iOS repos, one GDScript addon) | "Godot 4.2+" per the asset page. 4.6.3 reported working with Android v5.0.0 (forum user). 4.5 / 4.7 **UNCONFIRMED**. | Rewarded, interstitial, banner. UMP built in. Docs show rewarded example with test unit ids and server-side-verification custom data. | Addon from asset library / store; "AdMob Manager" menu downloads native deps on activation (re-run after a Godot upgrade). Uses Godot Android gradle build and iOS plugin. | Most-used option, active docs site. Licence UNCONFIRMED (check; likely MIT). Matters: forum report of rewarded failing on a physical Android device with ERR_CONNECTION_REFUSED (unanswered). Release dates UNCONFIRMED. |
| **B. godot-sdk-integrations/godot-admob** (cengiz-pz, Android and iOS plugins) | 4.x; exact versions UNCONFIRMED | Rewarded, UMP (UNCONFIRMED in detail) | Plugin per platform (asset store) | Smaller community; licence and dates UNCONFIRMED |
| **C. code-with-max/godot-android-admob-plugin** | 4.x (Android only) | Rewarded; UMP UNCONFIRMED | Android gradle plugin | Android only, so iOS needs another plugin |
| **D. Thin custom plugin around Google Mobile Ads SDK** | Ours to pin to 4.7.2 | Whatever we write; full UMP + ATT | Kotlin Android plugin + Swift/ObjC iOS plugin | Highest effort (est. 1–2 weeks plus upkeep every SDK bump). Fully ours; Google SDK terms apply. |
| **E. Other networks** (Unity LevelPlay, AppLovin MAX, Meta) as fallback | Few or no maintained Godot 4 plugins found | n/a | n/a | Not realistic without option D. Mediation is out of scope. |

Sources: https://github.com/poingstudios/godot-admob-plugin , https://poingstudios.github.io/godot-admob-plugin/latest/ad_formats/rewarded , https://store.godotengine.org/asset/poingstudios/admob/ , https://github.com/poingstudios/godot-admob-ios , https://godot-sdk-integrations.github.io/godot-admob , https://github.com/code-with-max/godot-android-admob-plugin , https://forum.godotengine.org/t/godot-admob-rewarded-ad-fails-on-android-with-err-connection-refused/143826

## Common capabilities (all options use Google's SDK)

- **API shape:** load (async, ids per platform) -> show -> callbacks: loaded / failed to load / shown / dismissed / **earned reward** (the only event that grants the reward). Offline surfaces as a load failure; there is no separate offline flag, so we check connectivity and load errors ourselves.
- **Consent:** Google UMP SDK covers EEA/UK consent forms; request before the first ad load. Needs the consent message set up in AdMob.
- **iOS ATT:** only needed if we track across apps. Non-personalised ads can skip the prompt; the plugin does not force it (UNCONFIRMED). Needs `NSUserTrackingUsageDescription` (in Georgian) only if we ask.
- **Test ads:** Google's public sample ids (rewarded Android `ca-app-pub-3940256099942544/5224354917`, iOS `.../1712485313`; from Google docs, re-check) and test devices. Real ids only from the owner's account.
- **Children:** the game may be family-oriented; owner decided Q1-age (general audience, not child-directed), so the child-directed flag stays off.

## Recommendation

1. **Use A (Poing Studios)** for M5, pinned to one release tag, wrapped by `AdsService`. Reasons: one addon for both platforms, UMP included, best docs, a reported run on Godot 4.6.
2. **Fallback: B**, same interface. Last resort: **D**, a thin custom plugin, if 4.7 export breaks A and upstream is slow.
3. **Gate at start of M5 (1 day):** build a debug APK and an iOS device build on 4.7.2 with test ids; confirm load, show, reward, UMP form. Also reproduce or rule out the ERR_CONNECTION_REFUSED report. This answers the risk in TECHNICAL_PLAN §9.

### Interface (client)

```gdscript
# AdsService (autoload). Stub until M5 returns from a debug setting.
enum Result { REWARDED, DECLINED, FAILED, OFFLINE }
func request_rewarded(kind: StringName) -> Result  # await; kind: &"free_life" | &"extra_moves"  (same ids as economy.json ads.*)
func is_available(kind: StringName) -> bool        # preloaded and online
```

Rules: reward only on the SDK's earned-reward event (dismissed without it = DECLINED); no connectivity or load error from no network = OFFLINE; any other SDK error or timeout (e.g. 10 s) = FAILED; game never blocks on ads; granting and the once-per-round limit live in game code, not in the plugin. Ad unit ids and kinds come from config, not code. The plugin sits in one adapter file so swapping A for B or D changes nothing else.

## Risks

- Godot 4.7 support not confirmed by any source found; plugin may lag Godot releases (mitigation: the M5 gate, pinned tags, fallback B/D).
- Android gradle build and iOS plugin setup add steps to `docs/tech/mobile-builds.md` (JDK, SDK, CocoaPods or SPM; our custom iOS simulator template may need ad libraries to have simulator slices: UNCONFIRMED).
- Policy: ad content in a Georgian-culture game, children's rules, and store review of the consent flow.
- Revenue-side server verification (SSV) is possible but not needed while the backend is parked; rewards are local, so client tampering can grant free lives. Accepted for an offline game.

## Owner actions before M5 (we create nothing)

1. Create an AdMob account (Google account); accept the terms.
2. Add payment and tax details (needed to get paid; not needed for test ads).
3. Register the app for iOS and Android, which needs store listings or at least bundle id / package name (`ge.supra.*` is still a placeholder; Apple Developer and Play Console accounts are owner decisions). Create one rewarded ad unit per use (Khinkali, extra moves). Send us the app ids and unit ids (not secrets, but keep them out of public docs if preferred).
4. Set up the UMP consent message and the GDPR/US messages in AdMob; fill in the privacy policy and store data-safety / App Privacy forms.
5. Audience / age rating: **already decided** (owner Q1-age, 2026-12-04): general audience, not a children's-category app → not child-directed; set the AdMob flags accordingly.
6. Link app-ads.txt only if we publish a developer website (optional).
