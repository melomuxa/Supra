# API contract v0: client ↔ backend

| | |
|---|---|
| **Status** | Draft v0 (P0). To be agreed with `game-developer` (client interface) and `game-designer` (config keys, analytics events) through the Team Lead. |
| **Date** | 2026-12-03 |
| **Owner** | backend-developer |
| **Backend choice** | [ADR-001](adr-001-backend-approach.md): Firebase behind our own `/v0` API. This contract is vendor-neutral except §3.4 (auth adapter). |

---

## 0. Principles

1. **Offline-first.** The game never waits on the network. On the device, the **local save is the source of truth**. Every backend call runs in the background and can be cancelled or retried.
2. **The server is the authority on money.** Premium currency, purchases and entitlements are granted **only** by the server. Whatever the client caches is for display only.
3. **Vendor-neutral.** Game code only sees `BackendService` and `AnalyticsService` (§1). The backend vendor appears in exactly one place: the auth adapter inside `HttpBackend`.
4. **Idempotent writes.** Every request that changes data carries a `client_op_id` (UUIDv4). The server remembers it for at least 30 days, so a retried request has no extra effect.
5. **Store facts, derive state.** The save stores facts, such as "level X won with 3 stars". Derived values, such as "highest unlocked level", are computed from those facts and never stored, so they cannot conflict.
6. **IDs come from data files.** `region_id`, `level_id`, item, booster, offer and product IDs come from the design and content data files. Never free text.
7. **Versioned.** The URL path carries `/v0`. Additive changes keep v0. Breaking changes go to `/v1`, and `/v0` keeps running until `client.min_version` excludes every client that still uses it.

---

## 1. Client-side interface (what `game-developer` codes against)

```
game code ──> ConfigProvider   SaveStore + SaveSync   PurchaseFlow   (UI)
                  │                  │                   │
                  └───────> BackendService <─────────────┘        AnalyticsService
                            ├─ OfflineBackend  (P1 ship)          ├─ LocalLogAnalytics (P1, playtests)
                            ├─ FakeBackend     (unit/QA tests)    ├─ NullAnalytics     (no consent)
                            └─ HttpBackend     (P2+)              └─ GameAnalyticsSink (P4)
```

Paths are suggestions. `game-developer` owns `client/` and decides.

### 1.1 Result and error types

```gdscript
# client/scripts/backend/backend_result.gd
class_name BackendResult
extends RefCounted

var ok: bool = false
var error: StringName = &""       # a BackendError code (§2.4) when ok == false
var data: Variant = null
var retry_after_s: float = 0.0    # > 0 when the server asked us to back off

static func success(p_data: Variant = null) -> BackendResult:
	var r := BackendResult.new()
	r.ok = true
	r.data = p_data
	return r

static func failure(p_error: StringName, p_retry_after_s: float = 0.0, p_data: Variant = null) -> BackendResult:
	var r := BackendResult.new()
	r.error = p_error
	r.retry_after_s = p_retry_after_s
	r.data = p_data
	return r
```

```gdscript
# client/scripts/backend/backend_session.gd
class_name BackendSession
extends RefCounted

var install_id: String = ""                      # UUIDv4, generated on first launch (§3.1)
var player_id: String = ""                       # UUIDv4 from server; "" when local-only
var is_online_account: bool = false              # false for OfflineBackend / not yet signed up
var linked_providers := PackedStringArray()     # e.g. ["apple"]; empty = anonymous
```

### 1.2 `BackendService`

Every method is a coroutine (call it with `await`), never throws, and returns a `BackendResult`. It must not block a frame.

```gdscript
# client/scripts/backend/backend_service.gd
class_name BackendService
extends RefCounted
## Abstract base. Subclasses: OfflineBackend, FakeBackend, HttpBackend.

signal session_changed(session: BackendSession)
signal wallet_changed(wallet: Dictionary)        # §6.7 shape

enum Feature { ACCOUNT, ACCOUNT_LINKING, TRANSFER_CODE, CLOUD_SAVE, REMOTE_CONFIG, PURCHASES, WALLET }

func supports(_feature: Feature) -> bool:
	return false

# --- Session / account (§3) ---
func get_session() -> BackendSession: return BackendSession.new()
func ensure_session() -> BackendResult: return _na()              # data: BackendSession
func link_account(_provider: StringName, _credential: Dictionary) -> BackendResult: return _na()
	# data: BackendSession. error LINK_CONFLICT → data = {"existing_player_id": String}
func switch_to_linked_account(_provider: StringName, _credential: Dictionary) -> BackendResult: return _na()
	# signs in to the account that owns the credential and merges the current account into it (§3.3)
func create_transfer_code() -> BackendResult: return _na()       # data: {code, expires_at}
func redeem_transfer_code(_code: String) -> BackendResult: return _na()
func delete_account() -> BackendResult: return _na()             # data: {scheduled_for}
func export_account_data() -> BackendResult: return _na()        # data: Dictionary (§3.5)

# --- Cloud save (§4) ---
func pull_save(_known_revision: int) -> BackendResult: return _na()
	# data: {revision: int, save: Dictionary, changed: bool}; revision 0 + {} = no cloud save yet
func push_save(_save: Dictionary, _base_revision: int) -> BackendResult: return _na()
	# data: {revision: int, save: Dictionary, merged: bool}

# --- Remote config (§5) ---
func fetch_config(_etag: String) -> BackendResult: return _na()
	# data: {etag: String, config_version: int, values: Dictionary, changed: bool, server_time: String}

# --- Wallet & purchases (§6) ---
func get_wallet() -> BackendResult: return _na()                 # data: wallet (§6.7)
func spend(_op: Dictionary) -> BackendResult: return _na()       # §6.8
func validate_purchase(_receipt: Dictionary) -> BackendResult: return _na()   # §6.4
func restore_purchases(_receipts: Array[Dictionary]) -> BackendResult: return _na()

func _na() -> BackendResult:
	return BackendResult.failure(BackendError.NOT_AVAILABLE)
```

Call sites must `await`, for example `var r: BackendResult = await backend.pull_save(rev)`. Awaiting a method that returns immediately, as `OfflineBackend` does, is harmless.

### 1.3 `AnalyticsService`

Fire-and-forget. It never awaits and never fails the caller.

```gdscript
# client/scripts/analytics/analytics_service.gd
class_name AnalyticsService
extends RefCounted

func set_consent(_allowed: bool) -> void: pass
func set_context(_key: StringName, _value: Variant) -> void: pass   # e.g. &"config_version", &"ab"
func track(_event: StringName, _params: Dictionary = {}) -> void: pass
func flush() -> void: pass
```

In debug builds, `track()` checks the event name and fields against `client/data/analytics_events.json`, which is generated from §7, and fails an `assert` on a mismatch.

### 1.4 Implementations

| Method | `OfflineBackend` (P1 ships with this) | `FakeBackend` (tests) | `HttpBackend` (P2+) |
|---|---|---|---|
| `supports(*)` | `false` for everything | configurable | per remote `feature.*` flags |
| `get_session` / `ensure_session` | local-only session (`is_online_account=false`), `ok` | in-memory account | §3 |
| link / switch / transfer / delete / export | `NOT_AVAILABLE` | in-memory | §3 |
| `pull_save` / `push_save` | `NOT_AVAILABLE` | in-memory server applying the **same `SaveMerge`** | §4 |
| `fetch_config` | `ok`, `{etag:"bundled", values:{}, changed:false}` | returns injected values | §5 |
| wallet / spend / purchases | `NOT_AVAILABLE` (store UI hidden: `feature.purchases=false`) | in-memory ledger | §6 |

`FakeBackend` knobs for QA: `latency_ms`, `offline: bool`, `fail_next(code, count)`, `inject_remote_save(dict)` (simulates another device), `clock_offset_s`.

Shared pure helpers (no Nodes, unit-tested):
- `SaveMerge.merge(a: Dictionary, b: Dictionary) -> Dictionary`, implementing §4.3.
- `ConfigProvider` layering: bundled defaults (`client/data/remote_config_defaults.json`) < last good cached config (`user://`) < freshly fetched config. A new config is applied only at a **safe point** (main map or app start), never mid-level.

### 1.5 Client sync rules

| When | Do |
|---|---|
| App start (after the first frame) | `ensure_session` → `fetch_config` (if older than `sync.config_refresh_s`) → `pull_save` → merge into the local save → `push_save` if local had changes |
| Level ends; collection item unlocked | schedule `push_save`, debounced by `sync.save_push_debounce_s` |
| App goes to background | try `push_save` now (best effort) |
| Account linked or switched | `pull_save` → merge → `push_save` |

- **Outbox** persisted at `user://backend/outbox.json`: the pending save push (only the latest, coalesced), pending purchases (until the server answers definitively), pending premium spends (in order). It survives app kills.
- Timeouts are 10 s. Retries use exponential backoff of 1 s × 2ⁿ, capped at 5 min, ±20 % jitter. Always honour `retry_after_s`.
- The game shows a blocking UI **only** for: the purchase flow (spinner up to 30 s, then a "pending" message), account link/switch/delete dialogs, and `UPGRADE_REQUIRED`.

---

## 2. Wire conventions (`HttpBackend` ↔ our API)

### 2.1 Endpoint and headers
- Base URL comes from **build config**, not remote config: prod `https://api.<domain>/v0`, dev = the Emulator Suite URL.
- Headers: `Authorization: Bearer <id_token>`, `X-Client-Version: 0.3.1`, `X-Platform: ios|android`, `X-Install-Id: <uuid>`, `X-Request-Id: <uuid>`, `Content-Type: application/json`.
- Every response includes `server_time` (RFC 3339 UTC). The client stores `server_offset = server_time - local_now` and uses it for event schedules.

### 2.2 Encoding
- JSON, UTF-8, `snake_case`. Server timestamps are RFC 3339 UTC strings. Client-written save timestamps are epoch **milliseconds** (`*_ms`, int).
- Amounts are integers. Money is never a float. Prices are store-provided `price_micros` (int) + `currency_code`.

### 2.3 Idempotency
Every mutating request has a `client_op_id`. If the server sees the same `client_op_id` again for the same player, it returns the stored first response with HTTP 200.

### 2.4 Errors
Body: `{"error": {"code": "INSUFFICIENT_FUNDS", "message": "developer text, never shown to players", "retry_after_s": 0}}`

| Code | HTTP | Client action |
|---|---|---|
| `NOT_AVAILABLE` | — (client-side) | Feature not in this build or backend; hide it |
| `OFFLINE`, `TIMEOUT` | — (client-side) | Retry later; game continues |
| `INVALID_ARGUMENT` | 400 | Bug: log `cloud_sync`/`purchase_failed`, don't retry the same payload |
| `UNAUTHENTICATED` | 401 | Refresh the token once; if that fails, `ensure_session` |
| `FORBIDDEN` | 403 | Log; stop that operation |
| `NOT_FOUND` | 404 | Per endpoint |
| `CONFLICT` / `LINK_CONFLICT` | 409 | §3.3 |
| `INSUFFICIENT_FUNDS` | 409 | Show the "not enough" UI; re-pull the wallet |
| `RECEIPT_INVALID` | 422 | Definitive: no grant, finish the store transaction, log |
| `PAYLOAD_TOO_LARGE` | 413 | Bug: log |
| `SCHEMA_UNSUPPORTED` | 422 | Client must update; stop syncing |
| `UPGRADE_REQUIRED` | 426 | Blocking update screen |
| `RATE_LIMITED` | 429 | Back off for `retry_after_s` |
| `UNAVAILABLE` / `INTERNAL` | 503 / 500 | Retry with backoff |

---

## 3. Auth and session

### 3.1 Identifiers
| ID | What | Where it comes from | Notes |
|---|---|---|---|
| `install_id` | UUIDv4 | Generated by the client on first launch, stored in `user://` | Never derived from hardware IDs (IDFV, Android ID, IDFA, GAID). A reinstall produces a new one. |
| `player_id` | UUIDv4 | Assigned by the server on the first `GET /v0/me` | Stable across providers and devices. Used as Apple `appAccountToken` and Google `obfuscatedAccountId`. |
| Auth UID | Vendor ID (Firebase UID) | Auth adapter | Internal. Mapped to `player_id` on the server and never used elsewhere. |

The session (`id_token`, about 1 h, plus `refresh_token`) is stored in `user://backend/session.json`.

### 3.2 Lifecycle

```
first launch ──(offline OK)──> local-only (no account)
   │ first time online and feature.cloud_save
   ▼
anonymous account  ──link(apple|google)──>  linked account
   │                         │ credential already used by another player
   │                         ▼
   │              LINK_CONFLICT → ask the player: "Load progress from your account?"
   │                         │ yes → switch_to_linked_account (merge, §3.3)
   ▼
delete_account → server data deleted (§3.5), back to local-only
```

- There is **no sign-out for anonymous accounts**, because signing out would lose access to the account. A linked account may sign out; the device then goes back to local-only, and the local save stays.
- iOS offers **Sign in with Apple**. Android offers **Google** (Play Games Services v2 or Sign in with Google, decided by the P2 spike). We request **no email or name scopes**.

### 3.3 Merging accounts
Every save field merges without loss (§4.3), so a conflict never asks the player "which save do you want to keep?":
`switch_to_linked_account` signs in to the existing account B, then calls `POST /v0/account/merge` with proof of the old account A. The server merges A's save into B, moves A's premium balance, ledger and entitlements to B, and marks A as retired (A is deleted after 30 days).

### 3.4 Endpoints
**Auth adapter** (vendor-specific, inside `HttpBackend` only; Firebase REST):

| Operation | Firebase call |
|---|---|
| Anonymous sign-up | `POST https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=<API_KEY>` `{returnSecureToken:true}` |
| Link / sign in with Apple or Google | `POST …/v1/accounts:signInWithIdp` with `postBody=id_token=<jwt>&providerId=apple.com\|google.com` (+ `nonce` for Apple). Pass the current `idToken` to **link**; omit it to **sign in**. `FEDERATED_USER_ID_ALREADY_LINKED` → `LINK_CONFLICT` |
| Refresh | `POST https://securetoken.googleapis.com/v1/token?key=<API_KEY>` `grant_type=refresh_token` |
| Sign in with transfer code | `POST …/v1/accounts:signInWithCustomToken` with the `sign_in_token` returned by redeem |

**Our API:**

| Method & path | Request | Response 200 | Phase |
|---|---|---|---|
| `GET /v0/me` | — | `{player_id, created_at, linked_providers:[…], flags:{}, server_time}`. Creates the player on the first call. | P2 |
| `POST /v0/account/merge` | `{client_op_id, source_id_token}` | `{player_id, save_revision, wallet}` | P2 |
| `POST /v0/account/transfer-codes` | `{client_op_id}` | `{code:"K7QF-2MXD-9TPA", expires_at}` (single use, 24 h) | P3, optional |
| `POST /v0/account/transfer-codes/redeem` | `{client_op_id, code}` | `{sign_in_token}`. The client signs in, then calls merge with its old token. | P3, optional |
| `DELETE /v0/account` | `{client_op_id}` | 202 `{scheduled_for}` | P3 (store requirement before P4) |
| `GET /v0/account/export` | — | `{profile, save, wallet, ledger:[…], purchases:[…]}` (max 1 per day) | P3 |

### 3.5 Deletion semantics
`DELETE /v0/account` immediately revokes tokens and deletes the auth user, the profile and the cloud save. Ledger and purchase records lose their link to the player and are kept only for refund and fraud handling (retention: see `data-and-privacy.md`). The client then asks: "Also erase progress on this device?"

---

## 4. Cloud save

### 4.1 Model
- The device keeps the full save locally and works without the cloud.
- The cloud holds a **merged replica**: `{revision: int, save: SaveDoc}`. `revision` increases by one on every change and doubles as the ETag.
- The merge function is **commutative, associative and idempotent**, so the order in which devices sync does not matter, and there is never an "overwrite?" dialog. Server (TypeScript) and client (GDScript) implement the same rules and run the same test vectors (§4.7).

### 4.2 Save document, schema 1

```json
{
  "schema": 1,
  "meta": { "updated_at_ms": 1764756000000, "updated_by": "c1b9…-install-uuid", "client_version": "0.2.0", "retired_slots": [] },
  "levels": {
    "kakheti.001": { "stars": 3, "best_score": 15420, "first_win_ms": 1764750000000 },
    "kakheti.002": { "stars": 1, "best_score": 8030,  "first_win_ms": 1764751000000 }
  },
  "unlocks": {
    "garment.kakheti.chokha":     { "at_ms": 1764752000000 },
    "recipe.kakheti.churchkhela": { "at_ms": 1764752100000 }
  },
  "counters": {
    "coins":              { "earned": { "c1b9…": 1200, "srv": 0 }, "spent": { "c1b9…": 300 } },
    "booster.hammer":     { "earned": { "c1b9…": 3,    "srv": 5 }, "spent": { "c1b9…": 2 } },
    "stat.levels_played": { "earned": { "c1b9…": 41 },             "spent": {} }
  },
  "flags": { "tutorial.first_swap": true },
  "prefs": {
    "language":        { "v": "ka", "t": 1764756000000 },
    "music_volume":    { "v": 0.6,  "t": 1764755000000 },
    "outfit.equipped": { "v": "garment.kakheti.chokha", "t": 1764755500000 }
  }
}
```

The IDs are examples. The real ones come from `game-designer`'s level format and `cultural-lead`'s content IDs.

| Section | Holds | Notes |
|---|---|---|
| `levels` | Only **won** levels: best stars, best score, first win time | Unlocked or next level, region progress and so on are **derived** |
| `unlocks` | Collection items (garments, recipes), unlocked regions | Unlocks are only ever added |
| `counters` | Anything you add to or subtract from: soft currency, booster inventory, stats | `balance = Σ earned − Σ spent`. Each install writes **only its own slot** (key = `install_id`). Slot `srv` is written **only by the server** (grants, refunds). |
| `flags` | One-way booleans (tutorial seen…) | Only ever `true` once set |
| `prefs` | Settings and choices | Last-writer-wins per key |

**Not in the save:**
- Premium currency and entitlements live in the server wallet (§6).
- Lives and timers stay on the device and are not synced, pending a `game-designer` decision.

### 4.3 Merge rules (normative)

`merge(a, b)`:

| Path | Rule |
|---|---|
| `schema` | `max`. If the result is higher than the client supports, that client **stops syncing** and shows the update prompt. |
| `meta.updated_at_ms` | `max`. `updated_by` and `client_version` are taken from the side with the higher `updated_at_ms` (tie → lexicographically larger `updated_by`). `retired_slots`: union. |
| `levels[id]` | Union of IDs. Per ID: `stars = max`, `best_score = max`, `first_win_ms = min of non-null`. |
| `unlocks[id]` | Union. `at_ms = min`. |
| `counters[name].earned[slot]`, `.spent[slot]` | Union of names and slots. Per slot: `max`. Slots listed in `meta.retired_slots` are dropped; their totals were already folded into slot `_retired` by the server. |
| `flags[k]` | Logical OR |
| `prefs[k]` | Higher `t` wins. Tie → the one whose `JSON.stringify(v)` is lexicographically larger. |
| unknown top-level keys | Taken from the side with the newer `meta` (see above) |

Because each slot is written only by its own install and only ever grows, `max` per slot never loses or double-counts a change. Revoking a grant means the server **increments** `spent.srv`; it never decreases `earned.srv`. A balance can go negative only through such a server revocation. The client then shows 0 and blocks spending.

### 4.4 Endpoints

| Method & path | Request | Response |
|---|---|---|
| `GET /v0/save` | header `If-None-Match: "<revision>"` | 200 `{revision, save, server_time}` · 304 unchanged · 404 → treat as `{revision:0, save:{}}` |
| `PUT /v0/save` | `{client_op_id, base_revision, save}` | 200 `{revision, save, merged, server_time}` |

What the server does on `PUT`:
1. Validate (§4.5).
2. Replace the incoming `srv` slots with the stored ones.
3. In one transaction: `result = merge(stored, incoming)`. If `result == stored`, return the stored revision. Otherwise write `revision + 1`.
4. `merged = (base_revision != stored.revision)`.

What the client does with the response: `local = merge(local_now, response.save)`, then store `last_synced_revision`. Local edits made while the request was in flight survive, because merge is idempotent.

### 4.5 Validation and limits
- Serialized size ≤ 64 KB; `schema` must equal a version the server supports, else `SCHEMA_UNSUPPORTED`.
- IDs match `^[a-z0-9_.:-]{1,64}$`. `stars` is an integer 0–3. Counters and scores are integers 0 … 2³¹−1. At most 32 slots per counter (the server folds slots of installs inactive for more than 12 months into `_retired` and lists them in `retired_slots`).
- A `t` or `*_ms` more than 1 day ahead of `server_time` is clamped to `server_time`.
- Trust model: soft progress (levels, coins, boosters in the player's own slot) is **trusted from the client**. It is a single-player game, so a cheater only changes their own experience. Leaderboards, if added, will need their own server checks.

### 4.6 Schema migrations
`schema` increases only for changes that affect merging. The client migrates the local save on load (pure function, tested), and the server migrates stored documents lazily on read. Old clients that see a newer schema stop syncing (§4.3), and the server rejects `PUT` requests with an old schema once `client.min_version` excludes those clients.

### 4.7 Test vectors (both implementations must pass)
| # | a | b | merge(a,b) |
|---|---|---|---|
| 1 | `levels.k1 = {stars:2, best_score:100}` | `levels.k1 = {stars:3, best_score:90}` | `{stars:3, best_score:100}` |
| 2 | `coins.earned={i1:100}, spent={i1:20}` | `coins.earned={i1:80, i2:50}, spent={i1:20}` | `earned={i1:100, i2:50}, spent={i1:20}` → balance 130 |
| 3 | `prefs.language={v:"en", t:10}` | `prefs.language={v:"ka", t:20}` | `{v:"ka", t:20}` |
| 4 | `flags.f=true` | `flags` has no `f` | `flags.f=true` |
| 5 | any `a` | `a` | `a` (idempotent), and `merge(a,b) == merge(b,a)` for vectors 1–4 |
| 6 | server stored `booster.hammer.earned.srv=5` | client `PUT` with `earned.srv=50` | stored keeps `srv=5` (rule §4.4 step 2) |

These vectors move to a shared JSON fixture file when code starts in P2 (location to be agreed with `qa-tester`).

---

## 5. Remote config

### 5.1 Flow
1. The client always ships `client/data/remote_config_defaults.json`, which holds every key in §5.3, so the game is complete offline.
2. When online, and at most once per `sync.config_refresh_s`: `GET /v0/config`. A good response is saved to `user://backend/config_cache.json`.
3. The new config is applied at the next safe point (§1.4).
   - An unknown key is ignored.
   - A value of the wrong type falls back to the default **for that key only**, and the client logs `config_applied` with an error.

### 5.2 Endpoint
`GET /v0/config?app_version=0.3.1&platform=android&locale=ka&install_id=<uuid>`. Auth is **optional**, because config may be needed before a session exists. Header `If-None-Match: "<etag>"`.
- 200 `{config_version, etag, values: {key: typed JSON value}, server_time}` · 304 unchanged.
- On the server, Firebase Remote Config server templates are evaluated with `install_id` as the randomization ID (for % rollouts). Firebase stores values as strings; the server converts them to the types in §5.3 using a key registry (`backend/config/keys.json`).

### 5.3 Keys and bundled defaults
Economy values are **`TBD-design`**. `game-designer` owns the numbers; the defaults below are placeholders only so the format is clear.

| Key | Type | Bundled default | Owner | Purpose |
|---|---|---|---|---|
| `config.version` | int | `0` | backend | Increases on every publish. Echoed in analytics. |
| `client.min_version` | semver string | `"0.0.0"` | Team Lead | Clients below it get a blocking update screen |
| `client.recommended_version` | semver string | `"0.0.0"` | Team Lead | Dismissible update prompt |
| `feature.cloud_save` | bool | `false` | backend | Kill switch |
| `feature.account_linking` | bool | `false` | backend | |
| `feature.transfer_code` | bool | `false` | backend | |
| `feature.purchases` | bool | `false` | backend | Hides the store when false |
| `feature.analytics_upload` | bool | `false` | backend | When false, analytics stay local only |
| `sync.save_push_debounce_s` | int | `30` | backend | |
| `sync.config_refresh_s` | int | `43200` | backend | Minimum time between fetches (12 h) |
| `economy.lives_max` | int | `5` (TBD-design) | game-designer | |
| `economy.life_regen_s` | int | `1800` (TBD-design) | game-designer | |
| `economy.level_rewards` | json | `{}` (TBD-design) | game-designer | e.g. `{ "per_star": {"coins": 10} }` |
| `economy.premium_offers` | json | `{}` (TBD-design) | game-designer | `offer_id → {price:{currency:"premium",amount:int}, grants:[…], instant:bool}` (§6.8). The server uses the **same values** to price spends. |
| `content.level_packs` | json | `[]` | game-designer | Manifest (§5.4). Empty = only bundled levels. |
| `live.events` | json | `[]` | game-designer | Schedule (§5.5) |
| `store.catalog` | json | `[]` | game-designer + backend | Display order, badges, placements. **Grants are server-side** (§6.2). |
| `ab.assignments` | json | `{}` | backend | Experiment → variant. Echoed in analytics. |
| `ui.motd_key` | string | `""` | cultural-lead | A **string-table key**, never free text, so ka/en stay reviewed |

### 5.4 Level pack manifest entry
`{ "pack_id": "kakheti_02", "region_id": "kakheti", "version": 3, "url": "https://…/packs/kakheti_02.v3.json", "sha256": "…", "size_bytes": 48211, "min_client_version": "0.4.0" }`

The client downloads a pack only when needed, checks its `sha256`, and stores it in `user://content/`. A pack can only add to or replace a bundled pack, and only with a higher `version`. If the download fails, the player gets the bundled content.

### 5.5 Live event entry
`{ "event_id": "2027_tbilisoba", "type": "bonus_rewards", "start_utc": "2027-10-02T00:00:00Z", "end_utc": "2027-10-04T00:00:00Z", "region_id": null, "params": {} }`

The client compares times using `server_offset` (§2.1) when it is known, and the device clock otherwise. Changing the device clock to cheat timed events is accepted, because the game is single-player. Event types and params are defined by `game-designer`. Any cultural naming goes through `cultural-lead`.

---

## 6. Wallet, purchases, entitlements (server-authoritative)

### 6.1 Currency classes
- **Soft** (earned in play only, e.g. `coins`): lives in save `counters`. The client is trusted.
- **Premium** (can be bought with money): lives in the **server wallet** only. Rule: *if real money can buy it directly or indirectly, it is premium or it is granted by the server.*

### 6.2 Product catalog (server data, `backend/catalog/products.json`)
```json
[
  { "product_id": "premium_100",        "type": "consumable",     "grants": [ { "kind": "currency", "id": "premium", "amount": 100 } ] },
  { "product_id": "starter_pack",       "type": "consumable",     "grants": [ { "kind": "currency", "id": "premium", "amount": 50 }, { "kind": "counter", "id": "booster.hammer", "amount": 3 } ] },
  { "product_id": "region_pass_svaneti","type": "non_consumable", "grants": [ { "kind": "entitlement", "id": "region.svaneti" } ] }
]
```
The same `product_id` is used in App Store Connect and Google Play Console. Grant kinds:
- `currency`: goes to the wallet.
- `counter`: goes to save `counters[id].earned.srv`.
- `entitlement`: a permanent flag.

The product list and amounts are `TBD-design`.

### 6.3 Purchase flow

```
Client                                   Our API                         Store API
  │ ensure_session (online required)
  │ bind account: Apple appAccountToken = player_id / Google setObfuscatedAccountId(player_id)
  │ store purchase UI ──> receipt (Apple JWS | Google purchase_token)
  │ persist receipt in outbox
  │ POST /v0/purchases/validate ──────────>│ verify ───────────────────────>│
  │                                        │<───────────── transaction info │
  │                                        │ dedupe (platform, transaction_id)
  │                                        │ write ledger + grants (1 transaction)
  │                                        │ Google: consume / acknowledge ─>│
  │<──── {status, grants, wallet, finish_transaction}
  │ if finish_transaction: Apple finish(); remove from outbox; show reward
```

### 6.4 `POST /v0/purchases/validate`
Request:
```json
{ "client_op_id": "uuid", "platform": "apple", "product_id": "premium_100", "placement": "store",
  "apple":  { "signed_transaction": "<JWS from StoreKit 2 jws_representation>" },
  "google": { "package_name": "…", "purchase_token": "…", "order_id": "GPA.…" } }
```
Only the block for the current `platform` is sent.

Response 200:
```json
{ "status": "granted", "transaction_ref": "apple:2000000812345678",
  "grants": [ { "kind": "currency", "id": "premium", "amount": 100 } ],
  "wallet": { "balances": { "premium": 140 }, "entitlements": [], "revision": 18 },
  "counters_srv": { "booster.hammer": { "earned": 5, "spent": 0 } },
  "finish_transaction": true, "server_time": "…" }
```

| `status` | Meaning | Client |
|---|---|---|
| `granted` | First time seen; grants applied | Finish, show reward |
| `already_granted` | This transaction was granted before (idempotent) | Finish, refresh wallet, no reward animation |
| `pending` | Ask to Buy / pending payment | Keep in outbox, show "pending", retry later |

Errors: `RECEIPT_INVALID` (definitive: bad signature, wrong app, revoked, unknown product) → finish the transaction, no grant, log `purchase_failed`. Transient errors → keep and retry. Apple redelivers unfinished transactions at app start.

**Server checks:**
- **Apple:** verify the JWS with the App Store Server Library's `SignedDataVerifier` (Apple root certificates, our `bundleId` and app Apple ID; Production first, then Sandbox). `productId` must be in the catalog. No `revocationDate`. `appAccountToken` should equal `player_id`; a mismatch is logged, not rejected, because grants are deduplicated globally by `transactionId`. (`verifyReceipt` is deprecated and not used.)
- **Google:** `purchases.productsv2.getproductpurchasev2(packageName, token)` must show the purchased state for a catalog product. Check `obfuscatedExternalAccountId` the same way as Apple's token. Then `purchases.products.consume` for consumables or `purchases.products.acknowledge` for non-consumables, done **by the server**, so the client never consumes. Google refunds purchases that are not acknowledged within 3 days, so the client retries validation aggressively.

### 6.5 Restore: `POST /v0/purchases/restore`
`{client_op_id, platform, receipts: [ …same blocks as 6.4… ]}` → `{entitlements, wallet}`.

Only **non-consumable entitlements** are restored. They follow the store account, so they may be re-granted to a new `player_id`. Consumables are never re-granted.

### 6.6 Refunds and revocation
- **Apple:** App Store Server Notifications v2 → `POST /v0/webhooks/apple` (signed payload verified). Handles `REFUND` and `REVOKE`.
- **Google:** Real-time developer notifications via Pub/Sub → `/v0/webhooks/google`, plus a daily `purchases.voidedpurchases.list` poll.
- Effect: a ledger entry that reverses the grant.
  - Premium currency is debited. The balance **may go negative**, and premium spends are blocked until it is ≥ 0.
  - Counter grants are reversed by incrementing `spent.srv`.
  - Entitlements are removed.

### 6.7 `GET /v0/wallet`
`{ "balances": { "premium": 140 }, "entitlements": [ "region.svaneti" ], "revision": 18, "server_time": "…" }`

The client caches this as `confirmed`. Displayed balance = `confirmed − pending offline spends`.

### 6.8 Premium spends: `POST /v0/wallet/spend`
Request: `{ "client_op_id": "uuid", "offer_id": "extra_moves_5", "context": { "level_id": "kakheti.012", "attempt": 2 }, "made_offline": false }`

Response: `{ "wallet": {…}, "counters_srv": {…} }` or `INSUFFICIENT_FUNDS`.

- The **server prices the offer** from `economy.premium_offers`. The client never sends an amount.
- **Offline spends** are allowed **only for `instant: true` offers**: things used up immediately, such as extra moves or a booster used in the current level. The cached balance minus pending spends must cover the price. They are queued in order and sent later with `made_offline: true`. The server always accepts them, even if the balance goes negative.
- Buying **inventory** (boosters for later) with premium currency requires being online, because the server writes the grant to `counters.*.earned.srv`.

---

## 7. Analytics events (shared with `game-designer`)

### 7.1 Rules
- **P1:** `LocalLogAnalytics` writes JSON lines to `user://analytics/events-YYYYMMDD.jsonl` (kept 7 days, 5 MB) in debug and playtest builds. Nothing is uploaded, and QA and the designer read the files.
- **P4:** events go to the analytics vendor (GameAnalytics, ADR-001) **only after consent** where consent is required (`data-and-privacy.md`). Without consent, `NullAnalytics` records nothing.
- **No personal data in events.** No free text, names or emails, and never `player_id` to the third-party vendor. IDs come only from data files.
- Revenue truth is the **server ledger**. Analytics revenue is approximate.
- Names are `snake_case`, at most 32 characters, and never renamed. To change an event, add a new one and deprecate the old.

### 7.2 Envelope (added automatically to every event)
| Field | Type | Notes |
|---|---|---|
| `event` | string | Name from §7.3 |
| `event_id` | uuid | For de-duplication |
| `ts_ms` | int | Client clock |
| `seq` | int | Increases by one per install |
| `session_id` | uuid | New session after 30 min in background |
| `install_id` | uuid | |
| `app_version`, `build` | string, int | |
| `platform`, `os_version` | string | |
| `game_locale` | `"ka"`\|`"en"` | The game's language setting, not the device locale |
| `config_version` | int | |
| `ab` | dict | `ab.assignments` |
| `offline` | bool | Whether the device was offline when the event happened |

### 7.3 Events v0
| Event | Fields | Notes |
|---|---|---|
| `session_start` | `session_index:int, since_last_s:int, launch:"cold"\|"warm"` | |
| `session_end` | `duration_s:int, levels_played:int` | Best effort (on going to background) |
| `tutorial_step` | `tutorial_id, step:int, action:"shown"\|"completed"\|"skipped"` | |
| **`level_start`** | `region_id, level_id, level_index:int, attempt:int, moves_total:int, goals:[{type, target}], boosters_preselected:[booster_id], lives_before:int` | `attempt` is 1-based per level, counting all prior starts |
| **`level_win`** | `region_id, level_id, attempt, moves_used:int, moves_left:int, score:int, stars:int, duration_s:int, boosters_used:int, continues_used:int, first_win:bool` | |
| **`level_fail`** | `region_id, level_id, attempt, reason:"out_of_moves"\|"quit"\|"app_closed", moves_used, moves_left, score, goals_progress_pct:int, duration_s, boosters_used, continues_used` | `app_closed` is sent at the next launch |
| `level_continue` | `region_id, level_id, attempt, continue_index:int, moves_added:int, offer_id, currency, amount:int` | Extra moves bought after running out |
| **`booster_used`** | `booster_id, region_id, level_id, attempt, phase:"pre_level"\|"in_level", move_index:int, source:"inventory"\|"bought_now"` | |
| `currency_change` | `currency:"coins"\|"premium"\|…, direction:"earn"\|"spend", amount:int, reason:"level_reward"\|"purchase"\|"offer"\|"continue"\|"booster"\|"event"\|"refund", item_id, balance_after:int` | Sources and sinks for the economy |
| `item_unlocked` | `item_type:"garment"\|"recipe"\|"region", item_id, region_id, source:"progress"\|"purchase"\|"event"` | |
| **`purchase_shown`** | `placement:"store"\|"out_of_moves"\|"booster_shortage"\|"offer_popup", product_ids:[…], offer_id` | |
| **`purchase_started`** | `product_id, placement, price_micros:int, currency_code` | The player tapped buy |
| **`purchase_cancelled`** | `product_id, placement, stage:"store_ui"\|"before_store"` | |
| **`purchase_pending`** | `product_id, placement` | Ask to Buy / pending payment |
| **`purchase_failed`** | `product_id, placement, stage:"store"\|"validation", error_code` | |
| **`purchase_completed`** | `product_id, placement, price_micros, currency_code, status:"granted"\|"already_granted", transaction_ref_hash` | **Only after server validation.** The hash is SHA-256 truncated to 16 hex characters. |
| `account_linked` | `provider, result:"linked"\|"merged"\|"failed"` | |
| `cloud_sync` | `direction:"pull"\|"push", result:"ok"\|"merged"\|"error", error_code, duration_ms:int` | |
| `config_applied` | `config_version, source:"bundled"\|"cached"\|"fetched", invalid_keys:[…]` | |
| `content_download` | `pack_id, version:int, result:"ok"\|"hash_mismatch"\|"error", bytes:int, duration_ms:int` | |

### 7.4 Funnel invariants (QA checks these)
- Every `level_start` is followed by **exactly one** `level_win` or `level_fail` with the same `(level_id, attempt)`. The client persists the open attempt, so an app kill produces `level_fail{reason:"app_closed"}` at the next launch.
- Every `purchase_started` is followed by exactly one of `purchase_completed`, `purchase_cancelled`, `purchase_failed` or `purchase_pending`. A pending purchase later resolves to completed or failed.
- `seq` has no gaps within an install, unless the buffer overflowed (cap 5,000 events, oldest dropped).

### 7.5 GameAnalytics mapping (P4)
| Ours | GameAnalytics |
|---|---|
| `level_start` / `level_win` / `level_fail` | Progression Start / Complete / Fail, with `progression01=region_id`, `progression02=level_id`, score |
| `currency_change` | Resource Source / Sink (currencies and item types declared at init) |
| `purchase_completed` | Business event (amount in minor units, `itemType="iap"`, `itemId=product_id`, `cartType=placement`). No receipt is sent. |
| everything else | Design event `"<event>:<key id>"` (e.g. `booster_used:hammer`) plus custom fields where the SDK supports them |
| `ab`, `config_version` | Custom dimensions 01 / 02 |

---

## 8. Not in v0 (planned)
- **Leaderboards:** Game Center and Play Games leaderboards through the platform plugins first (no backend). Cross-platform boards would get `/v0/leaderboards/*` with server-side score checks.
- **Push:** FCM/APNs through a native plugin. Needs consent and a privacy-label update.
- **Live ops beyond `live.events`**, friends, gifting.

## 9. To agree
- `game-developer`: §1 class and method names, outbox path, the sync triggers in §1.5, and that P1 ships with `OfflineBackend` + `LocalLogAnalytics`.
- `game-designer`: §4.2 save sections (and whether lives are synced), §5.3 economy keys, §6.8 the `instant` offers allowed offline, and the §7.3 event list and fields.
- `qa-tester`: where the shared fixtures live for §4.7 and §7.4.

## 10. Change log
- **v0, 2026-12-03:** first draft (P0).
