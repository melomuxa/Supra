# ADR-001: Backend approach

| | |
|---|---|
| **Status** | Proposed. Needs the owner's OK before any account is created or any money is spent. |
| **Date** | 2026-12-03 (phase P0 Kickoff) |
| **Author** | backend-developer |
| **Depends on** | `CLAUDE.md` (Godot 4 / GDScript, iOS + Android, offline-first) |
| **Related** | [`api-contract.md`](api-contract.md), [`data-and-privacy.md`](data-and-privacy.md) |

## 1. Context

We are making a single-player Match-3 game that has to work offline. A match-3 like this does not need a server to be played. The backend only has to:

1. keep the player's progress if they reinstall or change device (cloud save),
2. let us tune the economy, level packs and event schedules without shipping an app release (remote config),
3. grant paid currency and items only after the server has checked the store receipt (IAP validation),
4. tell us where players get stuck or churn (analytics),
5. later: leaderboards, friends, push notifications, live events.

Constraints: the team is small and made of agents, ops capacity is close to zero, we have no revenue before soft launch, Godot 4 has no first-party SDK from any of the big backend vendors, and the owner has to approve any spending.

### What the backend is needed for, and when

| Roadmap phase | Backend need | What runs |
|---|---|---|
| **P1 Prototype** | **None.** The game must ship and be tested with no backend. | Client uses `OfflineBackend` (see the API contract): the local save is the only save, config comes from bundled defaults, and analytics events go to a local log file for playtest review. Nothing leaves the device. |
| **P2 Vertical slice** | Anonymous account, Apple/Google linking, cloud save. Optional: remote config for tuning the slice. | First real backend. Developed against the Firebase Local Emulator Suite with a `demo-*` project ID, which needs no account. A real project is created only after the owner's OK. |
| **P3 Production** | Remote config for the economy, level packs and event schedule. Account deletion and export. Optional transfer code for moving progress between devices. | Same backend, more endpoints. |
| **P4 Soft launch** | IAP validation and the server-side wallet, refund handling, live analytics, consent flow, store privacy forms, a web page for deletion requests, age signals. | Same backend plus the analytics SDK. |
| **Post-launch** | Leaderboards (Game Center / Play Games first, which needs no backend), push notifications, live events, friends. | Revisit this ADR (see §9). |

## 2. Options considered

1. **Firebase** (Google): Auth, Cloud Firestore, Remote Config, Cloud Functions, Analytics.
2. **Supabase**: Postgres, GoTrue auth, Edge Functions. Open source and self-hostable.
3. **PlayFab** (Microsoft/Azure): a game backend-as-a-service with player data, title data, Economy v2 and leaderboards.
4. **Nakama** (Heroic Labs), in two forms: **(a)** managed on Heroic Cloud, **(b)** the open-source server we host ourselves.
5. **Custom service**: FastAPI + Postgres on a cheap VM (Hetzner/Fly.io) or with a managed Postgres such as Neon.

## 3. Comparison

### 3.1 Godot 4 support (checked 2026-12-03 through the GitHub API and the vendors' pages)

| Option | Client library | Type | Last release / last commit | iOS/Android export | Verdict |
|---|---|---|---|---|---|
| Firebase | `GodotNuts/GodotFirebase` (community): Auth, Firestore, RTDB, Functions, Storage, Remote Config | Pure GDScript over REST (HTTPRequest) | v6.0.6, 2026-05-27 / 2026-09-13; 689★ | Works on both because there is no native code | **OK.** Community-made but active. We don't even need it (see §6). |
| | `godot-x/firebase` (community): native Analytics, Crashlytics, FCM | Native `.xcframework`/`.aar` | 3.1.0, 2026-07-22; 44★; Godot ≥ 4.7 | Yes | Small project. Only needed if we want Firebase Analytics or Crashlytics. |
| Supabase | `supabase-community/godot-engine.supabase` | GDScript | Last release 2023-04-10 (4.x asset 4.0.2) / 2026-01-22; 240★ | REST, so in theory yes | **Weak.** Stale; a third-party fork says it stopped keeping up with Godot 4.3+. The plain REST API is fine. |
| PlayFab | `Structed/godot-playfab` (community, no Microsoft SDK) | GDScript | 1.3.1, 2024-12-19 (Godot 4.1) / 2026-06-18; 170★ | REST, so in theory yes | **Weak.** Shipped in *Dome Keeper* (desktop). Releases are slow. |
| Nakama | `heroiclabs/nakama-godot` (**official**) | GDScript + WebSocket | Tag v3.4.0, 2024-03-19 / master 2026-11-04; 791★. Server v3.42.0, 2026-11-03 | Yes | **Best SDK story.** Official, though tagged releases are rare. |
| Custom | None needed | `HTTPRequest` + JSON | n/a | Yes | **Full control.** We maintain the client code ourselves (about 300 lines). |

**Platform plugins.** We need these whichever backend we pick, and they are the bigger Godot risk:

| Need | Plugin | Status (2026-12-03) |
|---|---|---|
| Google Play Billing | `godot-sdk-integrations/godot-google-play-billing` | The Godot Foundation took it over (Godot blog, 2026-04-11). v3.3.0, 2026-07-27, Billing Library 9.1.0. Exposes `purchase_token` and `order_id`, and supports `setObfuscatedAccountId`. **Good.** |
| Play Games Services v2 | `godot-sdk-integrations/godot-play-game-services` | Foundation-maintained. v3.4.0, 2026-07-20. **Good.** |
| StoreKit 2 (iOS IAP) | `godot-sdk-integrations/godot-storekit2` | v0.2, 2025-09-18. Its README says "API isn't stable" and its transaction dictionary has **no transaction ID or JWS**, so the server cannot validate purchases with it as documented. **Not enough yet.** |
| | `xibbon/GodotApplePlugins` (Miguel de Icaza / Xibbon, MIT) | Build from 2026-11-30, 120★. StoreKit 2 exposes `jws_representation` and `transactionId`; also includes Sign in with Apple and Game Center. **Recommended for iOS**; re-check the Foundation plugin at P4. |
| Sign in with Google (Android) | Community plugins that use Credential Manager (e.g. a JavaClassWrapper-based one for Godot 4.7+) | Community only. Alternative: Play Games Services v2 (official). The choice is a P2 spike, see open questions. |

### 3.2 Feature fit

| Criterion | Firebase | Supabase | PlayFab | Nakama (Heroic Cloud / self-hosted) | Custom FastAPI + Postgres |
|---|---|---|---|---|---|
| Anonymous auth | Yes (`accounts:signUp` REST) | Yes ("Anonymous sign-ins") | Yes (CustomID/device login) | Yes (device auth) | Build it (JWT) |
| Apple / Google linking | Yes (`signInWithIdp` with the anonymous user's token links the accounts) | Yes (`signInWithIdToken`; linking an anonymous user to an ID-token identity: **verify**) | Yes (`LinkApple`, `LinkGoogleAccount`) | Yes (`LinkApple`, `LinkGoogle`, Game Center) | Build it (verify Apple/Google JWTs) |
| Cloud save | Firestore (we write the merge logic in Functions) | Postgres table + RLS or Edge Function | Player Data (key-value) | Storage engine with object versions (optimistic concurrency) | Postgres JSONB |
| Remote config | **Best**: Remote Config with console, conditions, % rollouts; server-side templates in the Admin SDK | Build it (table + Studio) | Title Data (no targeting) | Build it, or Satori (paid, from $600/mo) | Build it (JSON in git) |
| IAP validation (App Store Server API / Play Developer API) | Build it in Functions with Apple's App Store Server Library + `googleapis` | Build it in Edge Functions (Deno) | Built in (Economy v2 redeem APIs) | **Built in**: Apple incl. StoreKit 2 (≥ v3.37), Google, Huawei, refund notifications | Build it (Apple's Python library + Google API client) |
| Leaderboards | None (Firestore + Functions, or platform leaderboards) | SQL | Built in | **Built in**, plus tournaments | SQL |
| Analytics | GA4 for Firebase is free but needs a native SDK (community plugin) | None | PlayStream/Telemetry (metered); Insights is credit-based | Satori (paid) | None |
| Lock-in | Medium. Auth users and Firestore can be exported, Functions are plain Node. Contained by our own `/v0` API (§6). | Low (open source, Postgres) | **High** (proprietary API and data model) | Low–medium (Apache-2.0, Postgres, but Nakama-specific API) | None |
| Ops load | **Very low** (serverless, managed backups) | Low | Very low | Cloud: low / self-hosted: **high** (OSS runs on one node; clustering is Enterprise-only) | **High** (VM, OS patches, DB backups, TLS, uptime) |
| Local dev with no account | **Emulator Suite** with a `demo-*` project | Supabase CLI (Docker) | No | Docker | Docker |

### 3.3 Estimated monthly cost

**Assumptions** (Match-3 norms, our estimates): MAU ≈ 4 × DAU. Per DAU per day: 3 sessions, 5 debounced save pushes (≤ 10 KB), 3 save pulls, 2 config fetches, about 1 purchase validation per 50 DAU. About 80 analytics events per DAU per day go to the analytics vendor (GameAnalytics free tier, §5), not to our backend, except in the PlayFab variant where noted. Prices are list prices in USD, excluding VAT, as published on 2026-12-03.

| Option | 1k DAU | 10k DAU | 100k DAU | Confidence and notes |
|---|---|---|---|---|
| **Firebase** (Blaze, base Auth, Firestore regional) | **~$0** (within free quotas) | **~$2–10** | **~$75–200** | Medium. At 100k: ~30M Function calls/mo (~$12 invocations + compute), Firestore ~14M writes + ~22M reads (~$20–25), egress ~250 GB (~$30), logging. The free quotas are on the Firebase pricing page. |
| ↳ *if Auth is billed as Identity Platform with anonymous users counted* | +$0 | +$0 (40k MAU < 50k free) | **+~$1,650** (400k MAU) | **Uncertain.** Identity Platform charges $0.0055 → $0.0025 per MAU above 50k. Anonymous users stop counting only if 30-day auto-deletion is on, which we cannot accept. Check this when the project is created. |
| **Supabase** (Pro) | $25 | $25–45 | ~$1,050–1,150 | Medium. Pro includes 100k MAU, then $0.00325/MAU. **Unverified whether anonymous users count as MAU** (probably yes). Free tier pauses after 1 week of inactivity and has no backups, so it is for dev only. |
| **PlayFab** (pay-as-you-go) | ~$2–20 | ~$10–180 | ~$100–1,800 | **Low.** Profile writes cost $7.15 per million 1 KB blocks, so the bill depends heavily on save size and frequency. The upper figure includes telemetry at $2.75/M events. Dev mode is capped at **1,000 lifetime players per title**. |
| **Nakama on Heroic Cloud** | ~$600 | ~$600 | ~$600–1,200 | **Low.** No public price ("contact us"). Derived from the AWS Marketplace listing: Nakama CPU $13.33/day + DB CPU $6.67/day ≈ $600 per 30 days for the smallest pair. Support plans are extra (Studio Basic $2,000). |
| **Nakama self-hosted** | ~$10–30 | ~$25–60 | ~$100–300 | Medium on infrastructure, **plus ops time** (2–6 h/month routine and incident risk). Hetzner CPX22 is €19.49/mo after the 2026-06-15 price change; CX23 is €5.49 but has often been unavailable. |
| **Custom FastAPI + Postgres** | ~$10–25 | ~$25–60 | ~$100–300 | Medium, **plus ops time, plus 1–2 weeks more build time** than Firebase (auth, admin, config tooling). Neon Launch: $0.106/CU-hour, $0.35/GB-month. |
| Analytics (GameAnalytics) | $0 | $0 | $0 | Free tier. Raw-data export is a paid tier. |

At 100k DAU a Match-3 makes far more than any of these bills. The numbers that matter are the **$0 at 1k–10k** before revenue, and the **ops hours**, which this team does not have.

## 4. Decision

**Use Firebase, and talk to it only through our own vendor-neutral API.** No project exists until P2: until then everything runs on the local Emulator Suite. At P2 the project needs the Blaze plan, because Cloud Functions require it.

- **Auth:** Firebase Authentication, base product (*not* upgraded to Identity Platform). Anonymous accounts, linked later to Apple (iOS) and Google (Android). The client calls a handful of documented Identity Toolkit / Secure Token REST endpoints directly (sign-up, sign-in or link with an ID token, token refresh, and custom-token sign-in for the optional transfer code).
- **Everything else** goes through **our own HTTPS API `/v0/*`** running on **Cloud Functions (2nd gen, TypeScript)**: cloud save, config, wallet, purchases, account. **Firestore security rules deny all client access**, so only our Functions (Admin SDK) read and write data. The client never talks to Firestore.
- **Remote config:** Firebase Remote Config is the console where designers edit values. Our `GET /v0/config` evaluates it server-side with the Admin SDK's server templates, so the client sees a vendor-neutral JSON response. The client always ships defaults.
- **IAP:** our Functions verify purchases with Apple's App Store Server API and App Store Server Library (StoreKit 2 JWS; `verifyReceipt` is deprecated) and with the Google Play Developer API (`purchases.productsv2.getproductpurchasev2`, then `consume`/`acknowledge`). Grants are idempotent and written to a server-side ledger.
- **Analytics:** our own event schema is the source of truth (API contract §8). The sink is **GameAnalytics** (official vendor-maintained Godot SDK, free, built-in progression and resource events that match a Match-3 funnel). The fallback is Firebase Analytics through the native plugin.
- **Leaderboards (post-launch):** Game Center and Play Games leaderboards first, through the official or recommended plugins, which needs zero backend.
- **Godot client:** no Firebase SDK. The game developer writes a thin `HttpBackend` (about 300 lines of GDScript, `HTTPRequest`) behind the `BackendService` interface. `GodotNuts/GodotFirebase` is a reference, not a dependency.

**Why (the three main reasons):**
1. **Lowest cost and ops for this team.** About $0 up to roughly 10k DAU and about $75–200 at 100k DAU. No servers to patch, managed backups, and we can build and test everything locally in the Emulator Suite before the owner creates an account.
2. **It covers the actual needs with the least custom code.** Anonymous auth with Apple/Google linking is the security-sensitive part we should not write ourselves, and Firebase manages it. Remote Config gives the game designer a console with % rollouts for economy tuning without an app release. The custom code we do write (save merge, IAP and wallet, about 1.5–3 weeks) is code we would need on every option except Nakama and PlayFab.
3. **Godot and lock-in risk is contained.** We use only stable REST endpoints and our own `/v0` contract, so no native Firebase SDK sits on the critical path. Moving to Supabase, a custom service or Nakama later means re-implementing the `/v0` endpoints and exporting Auth and Firestore. The client and the save format stay as they are.

**Why not the others:**
- *Nakama:* the best Godot SDK and built-in IAP and leaderboards, but its strengths (realtime, matchmaking, chat) go unused in a single-player game. Heroic Cloud costs about $600/mo from day one, and self-hosting puts ops on a team that has no ops capacity.
- *PlayFab:* weak Godot SDK, the highest lock-in, a pricing model where every save byte is metered, and a dev mode capped at 1,000 players.
- *Supabase:* a good Postgres-based alternative with low lock-in, but it costs $25/mo from the first production day, has no remote-config console or rollouts, its MAU pricing is probably worse at 100k, and its Godot SDK is stale. **It is the first fallback** if Firebase becomes unsuitable.
- *Custom:* cheapest at scale and no lock-in, but it is the most code and the most ops, and auth is security-critical code. Revisit if the team gains an ops owner.

## 5. Consequences

**Positive**
- P1 ships with no backend at all, and the client codes against `BackendService` from day one.
- Nothing the client depends on is Firebase-specific except the auth adapter (4 REST calls, contract §3.4).
- Server-side authority over paid currency and entitlements is enforced, because the deny-all Firestore rules mean the client cannot write currency.

**Negative / risks, with mitigations**
- Cloud Functions require the **Blaze plan**, which means attaching a billing account. Budget alerts do *not* cap spending. Mitigation: a $10/month budget alert plus a documented kill-switch (a Pub/Sub budget notification that disables billing), and owner approval first.
- **Auth pricing risk** if Google forces the Identity Platform upgrade (§3.3). Mitigation: check this when the project is created, keep `player_id` independent of the Firebase UID in our data (we store our own `player_uuid`), and keep Supabase as the fallback.
- **No App Check in v0**: there is no Godot plugin for App Attest or Play Integrity. Endpoints can be scripted against. Mitigation: the server decides all currency, purchases are verified with the stores, per-player rate limits, and in a single-player game a cheater can only change their own progress.
- **Cold starts** on Functions (about 1–3 s). These calls run in the background, so the player does not wait on them.
- Firebase Auth stores **email and name from Google ID tokens** (see `data-and-privacy.md`). Mitigation options are listed there.
- Two vendors (Google + GameAnalytics) means two processors to cover in the privacy policy.

## 6. Architecture sketch

```
Godot client
  ├─ game code ──> ConfigProvider / SaveSync / PurchaseFlow / Analytics
  │                    │
  │               BackendService (interface)            AnalyticsService (interface)
  │               ├─ OfflineBackend   (P1, stub)        ├─ LocalLogAnalytics (P1)
  │               ├─ FakeBackend      (tests)           └─ GameAnalyticsSink (P4)
  │               └─ HttpBackend      (P2+)
  │                    │  HTTPS (HTTPRequest)
  ▼                    ▼
Firebase Auth REST (signUp / signInWithIdp / token refresh)   ← vendor adapter, 3 calls
Our API  https://api.<domain>/v0/*  (Cloud Functions 2nd gen, TypeScript, region europe-west1)
  ├─ Firestore (deny-all rules; Admin SDK only)
  │     players/{player_uuid}           profile, linked providers, flags
  │     players/{player_uuid}/save/main  {revision, doc}
  │     players/{player_uuid}/ledger/{op_id}   wallet ops (idempotency)
  │     purchases/{platform}:{transaction_id}  global uniqueness of grants
  ├─ Remote Config server template (designer edits in console)
  ├─ Secret Manager: Apple IAP key (.p8), Google Play service account
  ├─ Webhooks: Apple App Store Server Notifications v2; Google RTDN (Pub/Sub)
  └─ Scheduled jobs: Google voided-purchases poll (daily), deletion queue (daily)
Static content (level packs) on Firebase Hosting/Cloud Storage, SHA-256 checked by the client.
```

Repository layout when code starts (P2): `backend/functions/` (TypeScript), `backend/firestore.rules`, `backend/test/` (Emulator Suite integration tests and shared save-merge test vectors).

## 7. Implementation notes

- Region: **europe-west1** for Firestore and Functions (EU data at rest). Firebase Auth user records are stored by Google in the US. This is disclosed in the privacy policy.
- Secrets live only in Secret Manager; there are no service-account keys in the repo. The Firebase Web API key is an identifier, not a secret, and gets restricted to the Identity Toolkit and our bundle IDs.
- Tests: every Function is tested against the Emulator Suite in CI. The save-merge rules are tested with the same JSON test vectors as the GDScript `SaveMerge`.
- Cost guardrails: Functions `maxInstances`, per-player rate limits, and request size limits (save document ≤ 64 KB).

## 8. Reversibility

| Piece | How to leave |
|---|---|
| Auth | `firebase auth:export` exports provider UIDs. Our `player_uuid` is the stable key, so a new auth provider maps provider subject → `player_uuid`. |
| Data | Firestore export → JSON → Postgres JSONB. The documents are small and few in kind. |
| Server code | Plain TypeScript handlers behind a thin HTTP adapter, so they port to Cloud Run, Supabase Edge or Node on a VM. |
| Remote config | Template JSON export. The client only knows `/v0/config`. |

## 9. What would change this decision

- **Real-time or social scope** (PvP, guilds, chat, live tournaments with server timers) → **Nakama**, self-hosted at first, Heroic Cloud once revenue covers about $600/mo.
- **Firebase Auth billed per anonymous MAU** with no workaround, or Functions/egress costs above about $500/mo → move auth and the API to **Supabase** or a **custom** service behind the same `/v0` contract.
- The owner requires **all personal data, including auth, to stay in the EU** → **Supabase (EU region)** or **custom on an EU host**.
- Google deprecates or breaks the Identity Toolkit REST endpoints we use, or Godot TLS/HTTP problems appear on a target platform → a custom JWT auth service.
- The team gets a person who owns ops → **custom** becomes the cheapest option at scale.

## 10. Open questions (for owner / Team Lead)

1. OK to create a Firebase project (Spark) at the start of P2, and to upgrade to **Blaze** with a $10 budget alert when Functions go live? Expected cost is $0.
2. Android sign-in: **Play Games Services v2** (official plugin, no email collected, auto sign-in) or **Sign in with Google** (community plugin, Firebase stores the email)? I lean towards PGS. Needs a P2 spike to confirm Firebase REST support for the Play Games provider.
3. Cross-platform progress transfer (iOS ↔ Android): is a provider-free **transfer code** (P3, in the contract as optional) enough, or should both platforms offer Google sign-in?
4. Analytics vendor: OK to add the **GameAnalytics** SDK in P4? It is a third-party SDK, so the game developer's rules require owner approval.
5. Which legal entity is the data controller, and where is it based (Georgia? EU?)? This affects the privacy work.

## 11. Sources (accessed 2026-12-03 unless stated)

- GitHub REST API repository metadata and releases, queried 2026-12-03: `heroiclabs/nakama-godot`, `heroiclabs/nakama`, `GodotNuts/GodotFirebase`, `supabase-community/godot-engine.supabase`, `Structed/godot-playfab`, `godot-sdk-integrations/{godot-google-play-billing, godot-play-game-services, godot-storekit2}`, `xibbon/GodotApplePlugins` (source `Sources/GodotStoreKit/StoreTransaction.swift`), `godot-x/firebase`, `godotengine/godot` (4.7.2-stable, 2026-08-18).
- Godot blog, "Godot Mobile update — April 2026" (2026-04-11): https://godotengine.org/article/godot-mobile-update-apr-2026/
- Firebase pricing: https://firebase.google.com/pricing (Remote Config fetch pricing from 2026-09-01; Functions and Storage need Blaze)
- Firestore pricing: https://cloud.google.com/firestore/pricing ($0.03/100k reads, $0.09/100k writes, us-central1)
- Identity Platform pricing and anonymous auto-cleanup: https://cloud.google.com/identity-platform/pricing, https://firebase.google.com/docs/auth/android/anonymous-auth
- Supabase pricing: https://supabase.com/pricing
- PlayFab pricing: https://developer.microsoft.com/en-us/games/products/playfab/pricing/ (dev mode 1,000 lifetime players; meter prices)
- Heroic Labs pricing: https://heroiclabs.com/pricing (Nakama: contact sales; Satori from $600/mo; support plans). AWS Marketplace Heroic Cloud listing: https://aws.amazon.com/marketplace/pp/prodview-zfxkalyjehlh2 (Nakama CPU $13.33/day, DB CPU $6.67/day)
- Nakama IAP validation: https://heroiclabs.com/docs/nakama/concepts/iap-validation/ ; clustering is Enterprise-only: https://heroiclabs.com/docs/nakama/getting-started/architecture/ and https://forum.heroiclabs.com/t/questions-about-the-capabilities-of-nakama-open-source/1783
- Hetzner price adjustment (effective 2026-06-15): https://docs.hetzner.com/general/infrastructure-and-availability/price-adjustment/ ; figures via https://northflank.com/blog/hetzner-cloud-server-price-increases (third-party, 2026)
- Neon pricing: https://neon.com/pricing
- Apple: `verifyReceipt` deprecated; App Store Server API and Library: https://developer.apple.com/documentation/appstorereceipts/verify-receipt , https://developer.apple.com/videos/play/wwdc2024/10062/
- Google Play Developer API: https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.productsv2/getproductpurchasev2 ; release notes: https://developer.android.com/google/play/billing/play-developer-apis-release-notes
- GameAnalytics Godot SDK: https://docs.gameanalytics.com/integrations/sdk/godot (Asset Library v3.0.1, 2026-05-18, Godot 4.5)

**Where pricing is uncertain:** Heroic Cloud (no public price), PlayFab (block-based metering), Supabase (whether anonymous users count as MAU), Firebase Auth (base product vs Identity Platform for new projects), Hetzner (availability after the 2026 changes). Re-check all of these before P2 and before P4.
