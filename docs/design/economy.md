# Economy v0.2 — no currency

Rewritten to the owner spec (§4, §5) and Q14/Q14b/Q20/Q23. The model is [`economy.csv`](economy.csv) (one row per rule) mirrored by [`client/data/economy.json`](../../client/data/economy.json) (the file the client reads). `python3 docs/design/tools/economy_model.py` prints the flow numbers below. Reasons for each number: [`decisions.md`](decisions.md).

## 1. What exists

| thing | rule |
|---|---|
| **Golden Khinkali** (lives) | Max 3. +1 every 20 min (full refill 60 min), computed from saved timestamps so the timer runs while the app is closed; no timer at max. If the device clock moves backwards, keep the earliest safe value (no free lives). |
| **Cost** | Winning: 0. Quitting before the first move: 0. **A fail costs 1**: running out of moves with the +5-moves ad unused or declined, or quitting after the first move. `level_lost` (rules R-126) is not the charge: the Khinkali is taken when the player leaves the fail screen without using the +5 offer (R-127). |
| **Out of Khinkali** | Wait for the timer, or watch a rewarded ad: **+1 Khinkali** per ad (shown only below max; no daily cap proposed — owner to confirm). Starting a round needs ≥1 Khinkali; at 0 the player can still browse the map, albums and settings. |
| **+5 moves ad** | Once per round, offered on the fail screen (UX may restrict it to near-misses). Never required. |
| **Boosters** | Only **Chokha Whip** and **Mountain Wind**, no move cost, **earned only** — no purchase, no currency. Inventory cap 5 each. |
| **Stars** | 1–3 per round from the score thresholds; progress and bragging only, never spendable, never a gate. |

## 2. Booster grants (all one-time, none repeatable by replaying)

| source | Whip | Wind |
|---|---|---|
| Tutorial for each booster | 1 | 1 |
| First win of a city's boss round (= city completion) | 1 | 1 |
| Completing a region (extra) | 1 | 1 |

Over the 11 launch cities this is 15 of each (cap 5 means the player must use them; extra grants are lost and the UI says so).

## 3. Flow numbers (first guesses; model assumptions in `economy_model.py`)

- One 10-round city: ≈15 attempts, ≈5 fails, ≈30 min of play.
- 3 Khinkali stored + ≈1.5 regenerated while playing → ≈14 min of forced waiting per city without ads. Watching ads (opt-in) removes it.
- Recalibrate after the first playtest with real pass rates.

## 4. Monetisation and dark-pattern check

- Revenue = **rewarded ads only** (Q2/Q20). No IAP, no coins, no shop, no interstitials, no banners.
- Every ad is opt-in with a visible close; no ad is required to progress; no round, region, recipe or garment is behind an ad.
- Flags for the owner: (a) the +1 Khinkali ad has no daily cap — generous to players, revenue-neutral risk; (b) Khinkali waiting is a soft pressure to watch ads; keep timer wording neutral (no countdown red, no guilt text); (c) never tie the assist/DDA to ad views (TECHNICAL_PLAN §2a); (d) the fail screen must not hide the "no, thanks" action.
- Without any purchases, ads are the only revenue: expect low ARPU; this is the owner's choice.
