# Data and privacy (v0)

| | |
|---|---|
| **Status** | Draft v0 (P0), 2026-12-03. Owner: backend-developer. |
| **Read with** | [ADR-001](adr-001-backend-approach.md), [API contract](api-contract.md) |
| **Not legal advice.** | Items marked **[LAWYER]** need a qualified lawyer before P4 (soft launch). |

## 1. Principles
1. **Collect as little as possible.** Use random, pseudonymous IDs only. No names, emails, contacts, location, advertising IDs or free-text input.
2. **P1 collects nothing.** Without a backend and without SDKs, nothing leaves the device.
3. **The same privacy for every player.** The game may attract children, so the defaults are safe for children (§5).
4. **Add to the inventory first.** Any new field in the save, events or config goes into §2 *before* it ships.

## 2. Data inventory

| Data | Example | From phase | Stored where | Why | GDPR basis | Retention |
|---|---|---|---|---|---|---|
| `install_id` | random UUIDv4 | P1 (device only), P2 (sent) | Device; our DB (save slot keys) | Telling installs apart; save merge | Contract (Art. 6(1)(b)) | Same as the account |
| `player_id` + auth UID | UUIDv4 / Firebase UID | P2 | Firebase Auth (US), Firestore (EU, europe-west1) | Account, cloud save, purchases | Contract | Until deletion or inactivity (§3) |
| Apple user ID (`sub`) | opaque string | P2 (if linked) | Firebase Auth | Restoring the account on a new device | Contract | Same as the account |
| Google user ID (`sub`) **+ email, name, photo URL** | `…@gmail.com` | P2 (if linked with Sign in with Google) | Firebase Auth | Firebase stores these claims from the Google ID token, but **we don't need them** | Contract | Same as the account. **Avoid** (§7). |
| Cloud save | level stars and scores, unlocks, counters, settings | P2 | Firestore | Progress on reinstall or a new device | Contract | Same as the account |
| Wallet ledger and purchase records | product, transaction ID, store, time, price, storefront country | P4 | Firestore | Granting what was paid for; refunds; fraud | Contract; legal obligation; legitimate interests | Pseudonymized on account deletion, kept ≤ 3 years **[LAWYER]** |
| Server request logs | IP address, user agent, request ID, `player_id` | P2 | Google Cloud Logging | Security, debugging, abuse prevention | Legitimate interests (Art. 6(1)(f)) | 30 days (platform default) |
| Config request parameters | app version, platform, game language, `install_id` | P2 | Not stored beyond request logs | Targeting config and rollouts | Legitimate interests | 30 days (logs) |
| Analytics events (§7 of the contract) | `level_fail`, `booster_used`, … | P1: **device only** (playtest builds). P4: uploaded. | P1: device file (7 days). P4: GameAnalytics | Game balancing, finding where players churn | **Consent** (§4) | Shortest the vendor offers **[check vendor settings]** |
| Device data collected by the analytics SDK | device model, OS, country from IP, vendor's own device ID (possibly IDFV) | P4 | GameAnalytics | Analytics | Consent | Vendor retention |
| Transfer codes | `K7QF-2MXD-9TPA` | P3 (optional) | Firestore | Moving progress between devices | Contract | 24 h, single use |
| Firestore backups | everything above | P2 | Google Cloud Storage (EU) | Disaster recovery | Legitimate interests | 30 days rolling |

**Not collected:** name, email (except the Google caveat above), phone, contacts, precise or coarse location (beyond the analytics vendor's country-from-IP), photos, microphone, advertising ID (IDFA/GAID), health data, browsing history, user-generated text, chat.

## 3. Retention rules
- Anonymous accounts that were **never linked**: deleted after **24 months** without activity. The local save on the device is unaffected, and the device gets a new account if the player comes back.
- **Linked** accounts: deleted after **36 months** without activity **[owner/LAWYER]**.
- When an account is deleted:
  - Auth user, profile and save are deleted immediately.
  - Ledger and purchase rows lose their `player_id` and are kept for refunds and chargebacks for at most 3 years.
  - Backups age out within 30 days.
- Merged (retired) accounts are deleted 30 days after the merge.

## 4. GDPR basics (and Georgian law)
- **Roles:** the studio's legal entity is the **controller** (**which entity? open question**). Google (Firebase) and GameAnalytics are **processors**. Accept their data processing terms: the Firebase/Google Cloud Data Processing and Security Terms, and the GameAnalytics EU Data Processing Addendum.
- **Consent for analytics:**
  - GameAnalytics' developer policy requires player consent for analytics.
  - Its SDK reads and stores identifiers on the device, which falls under ePrivacy Art. 5(3).
  - So: show a short ka/en **consent prompt before initialising the SDK**, and do not initialise it without consent.
  - A setting lets the player withdraw consent at any time.
  - **[LAWYER]**: whether we must ask everyone or only in some regions.
- **Rights:**
  - Access and portability: `GET /v0/account/export`.
  - Erasure: `DELETE /v0/account` and a web form.
  - Objection and withdrawal: the analytics toggle.
  - Rectification: nothing to rectify, because we hold no profile data.
  - Answer requests within 1 month, through a support email on the privacy policy (owner to provide).
- **International transfers:** Firebase Auth user records are stored in the US, and the analytics vendor's location needs checking. We rely on SCCs / the EU-US Data Privacy Framework **[LAWYER]**.
- **EU representative (Art. 27):** if the controller is **not established in the EU** but offers the game to EU players, it probably needs an EU representative **[LAWYER]**.
- **Privacy policy** in **en and ka** at a public URL, linked from the store listings and from Settings in the game. **[LAWYER drafts]**
- **Security:**
  - TLS everywhere; Firestore rules deny all client access; least-privilege service accounts.
  - Secrets in Secret Manager; no personal data in logs beyond the pseudonymous `player_id`.
  - Breach process: assess, then notify the authority within 72 h if required **[owner]**.
- **Georgia:** the Law of Georgia on Personal Data Protection (adopted 14 June 2023, in force 1 March 2024) is GDPR-aligned. Supervisory powers reportedly moved from the Personal Data Protection Service to the State Audit Office on 2 March 2026 (**verify**). If the studio is established in Georgia, this law applies, and GDPR also applies when the game is offered to people in the EU **[LAWYER]**.

## 5. Children
- **Audience (proposed):** a **general-audience** game, not directed at children. But the theme (food, costumes, travel) and the genre will attract children, so every player gets child-safe defaults:
  - no ads, or at least no personalised ads;
  - no chat, user-generated content or free-text input;
  - no social features;
  - no email collection;
  - analytics only with consent;
  - no randomised paid items. If loot boxes are ever added: disclose the odds (store rules) and check Belgium and the Netherlands.
- **Don't opt in** to Apple's Kids Category or Google's Designed for Families **unless the owner decides to target children**. Both restrict third-party SDKs (analytics and ads). Declaring an under-13 target audience on Google Play brings the Families Policy into force. **[Owner decision + LAWYER]**
- **COPPA (US):** the amended Rule has applied since **22 April 2026**. If we are child-directed or a "mixed audience" service, or we know a user is under 13, then a persistent identifier used for anything beyond "support for internal operations" needs verifiable parental consent.
  - Save, purchases and security count as internal operations.
  - Whether our analytics counts is **[LAWYER]**. Until that is answered: no analytics for users known to be under 13.
- **GDPR Art. 8:** consent-based processing for users under the national age (13–16, by country) needs parental consent. We treat them as "no analytics consent".
- **Age signals (P4 work item):**
  - US state **App Store Accountability Acts** require developers to use the stores' age-category and parental-consent signals:
    - Texas: in effect after the Fifth Circuit stayed the injunction on 28 May 2026.
    - Utah: enforcement from 31 December 2026.
    - Louisiana: delayed to 1 July 2027.
    - Alabama: from 1 January 2027.
  - The signals come from Apple's **Declared Age Range API** and Google Play's **Age Signals API**. Google's global rollout was announced for the end of 2026.
  - Neither has a known Godot plugin, so a small native plugin is needed (`game-developer`).
  - Use the signals to (a) skip the analytics consent prompt and keep analytics off for minors, and (b) respect parental-consent rules for purchases where the law requires it. **[LAWYER: which of these apply to us]**
  - **No age gate of our own in P1–P3.** Decide at P4 with the lawyer.
- **Purchases by minors:** Apple Ask to Buy and Google pending purchases are handled as `pending` (contract §6.4).

## 6. Store disclosures

### 6.1 Apple App Privacy label
| Apple data type | P1 | P2–P3 | P4 | Linked to user | Purpose |
|---|---|---|---|---|---|
| *(nothing)* | **"Data Not Collected"** | | | | |
| Identifiers → User ID | | ✓ | ✓ | Yes | App Functionality |
| User Content → Gameplay Content | | ✓ | ✓ | Yes | App Functionality |
| Purchases → Purchase History | | | ✓ | Yes | App Functionality |
| Identifiers → Device ID (analytics SDK) | | | ✓ | Yes (conservative) | Analytics |
| Usage Data → Product Interaction | | | ✓ | Yes (conservative) | Analytics |
| Contact Info → Email | | only if Google sign-in is offered on iOS (**don't**) | | | |
| Diagnostics → Crash/Performance | | | only if a crash SDK is added | | |

- **Tracking: No**, as long as there are no ad SDKs or IDFA. Adding ads in P4 means the ATT prompt and a label update.
- iOS also needs a **privacy manifest** (`PrivacyInfo.xcprivacy`) for the app and for each third-party SDK. `game-developer` should check whether our Godot version's iOS export creates one. If not, add it to the exported Xcode project.

### 6.2 Google Play Data safety
| Google category → type | From | Purpose | Notes |
|---|---|---|---|
| Device or other IDs | P2 | App functionality (P4: + Analytics) | `install_id`, `player_id`, analytics SDK ID |
| App activity → App interactions / Other actions | P2 | App functionality (P4: + Analytics) | Cloud save, gameplay events |
| Financial info → Purchase history | P4 | App functionality | Store transaction records |
| Personal info → Email address | only with Sign in with Google | Account management | Avoid by using Play Games Services (§7) |

- **Encrypted in transit:** yes.
- **Users can request deletion:** yes, in the app and through a **web link** (required for apps that let users create accounts).
- **Data shared:** none. Processing by our service providers (Google, GameAnalytics) is not "sharing" in Google's definition.
- The target audience declaration must match §5.

### 6.3 Account deletion (both stores)
- **Apple 5.1.1(v):** apps that support creating an account must offer deletion **inside the app**. We do: Settings → Delete account (P3).
- **Google Play:** an in-app path **plus a web page** for deletion requests (P4). The web page verifies the request with a transfer code or the player ID shown in Settings.
- Whether accounts created silently as anonymous count as "account creation" is unclear **[LAWYER / App Review]**. We offer deletion either way.

## 7. Engineering rules (privacy by design)
- IDs are random UUIDs. No hardware IDs, IDFA/GAID or fingerprinting.
- Sign in with Apple **without** the email or name scopes.
- On Android, prefer **Play Games Services v2**, which gives no email. If Sign in with Google is used, test in the P2 spike whether the email/name/photo copied into Firebase Auth can be removed after linking. If not, declare the email (§6).
- No personal data in logs or analytics. Never send `player_id`, transaction IDs (only their truncated hash) or free text to the analytics vendor.
- The analytics SDK is **not initialised** before consent. Withdrawing consent stops it and clears its local queue.
- A change to the save, events, config or SDKs updates this file **and** the store forms before release (QA release checklist item).

## 8. Needs a lawyer (summary)
1. The controlling entity and its establishment (Georgia, EU, other), which laws apply, and whether an EU representative (Art. 27) is needed.
2. Privacy policy and terms in en and ka.
3. Analytics consent: global or by region. Does COPPA's "internal operations" exception cover our analytics?
4. Audience classification (general / mixed / child-directed) for COPPA, Apple Kids and Google Families, and whether we need our own age gate.
5. App Store Accountability Acts (TX, UT, LA, AL, and newer states): do they apply to us, and what must we do?
6. Retention of purchase and ledger records (tax, chargebacks).
7. International transfers (Firebase Auth in the US; analytics vendor location).
8. Georgian supervisory authority (PDPS → State Audit Office?) and any registration duties.
9. Do silently created anonymous accounts trigger the account-deletion rules?
10. Odds disclosure and loot-box law, if randomised paid items are ever added.

## 9. Sources (accessed 2026-12-03)
- Apple App Review Guideline 5.1.1(v) account deletion: https://developer.apple.com/support/offering-account-deletion-in-your-app
- Google Play account deletion requirements: https://support.google.com/googleplay/android-developer/answer/13327111
- FTC amended COPPA Rule (Federal Register, 22 April 2025; compliance date 22 April 2026): https://www.federalregister.gov/documents/2025/04/22/2025-05904/childrens-online-privacy-protection-rule
- App Store Accountability Acts status: Wiley (2026) https://www.wiley.law/alert-Key-Developments-With-State-App-Store-Accountability-Acts-as-Texas-Act-Takes-Effect ; FPF comparison (June 2026) https://fpf.org/blog/comparing-enacted-app-store-accountability-acts/ ; MoFo https://www.mofo.com/resources/insights/251111-texas-targets-app-stores-with-new-accountability-law
- Google Play Age Signals API (Android Developers Blog, July 2026): https://android-developers.googleblog.com/2026/07/google-play-age-signals-api-safer-experiences.html ; Apple Declared Age Range: https://developer.apple.com/documentation/declaredagerange
- GameAnalytics developer policy (processor role; consent requirement; device IDs are personal data): https://gameanalytics.com/developer-policy/ ; privacy notice: https://gameanalytics.com/privacy/
- Law of Georgia on Personal Data Protection: https://matsne.gov.ge/en/document/view/5827307 ; DLA Piper summary (notes the transfer to the State Audit Office): https://www.dlapiperdataprotection.com/index.html?t=law&c=GE
- Firebase anonymous auth auto clean-up and Identity Platform billing: https://firebase.google.com/docs/auth/android/anonymous-auth
