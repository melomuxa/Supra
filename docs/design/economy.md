# Economy v0.3 — no currency, no free fails (M3)

Status: **current** (built in M3; the numbers are checked against `client/data/economy.json`; `economy.csv` is current too and has no header line so that the model script can parse it).

Rewritten to the owner spec (§4, §5) and Q14/Q14b/Q20/Q23, then updated 2026-12-05 for **Q35** (lives count from round 1 — no free fails), **Q36** (the +1 Khinkali ad is capped at 5 a day), **Q33/Q41** (help-only assist, never reads ads) and the mid-level resume. The model is [`economy.csv`](economy.csv) (one row per rule) mirrored by [`client/data/economy.json`](../../client/data/economy.json) (the file the client reads). `python3 docs/design/tools/economy_model.py` prints the flow numbers below. Reasons for each number: [`decisions.md`](decisions.md) (D-310..D-320).

## 1. What exists

| thing | rule |
|---|---|
| **Golden Khinkali** (lives) | Max 3. +1 every 20 min (full refill 60 min), computed from saved timestamps so the timer runs while the app is closed; no timer at max. If the device clock moves backwards, keep the earliest safe value (no free lives). |
| **Cost** | Winning: 0. **A fail costs 1 Khinkali, from the very first round** (Q35: no grace, no free fails). The Khinkali is taken when the attempt ends in a fail, never at round start. |
| **Fail (definition)** | An attempt is a *fail* when it does not end in a win and one of these happens: (a) the player runs out of moves and leaves the fail screen **without taking the +5-moves offer**; (b) the round is **lost again after the +5-moves ad** (the ad is a second chance, not insurance); (c) the player **quits after the first move**. At most one Khinkali and one assist-streak step per attempt. |
| **Not a fail** | A win (also after the +5 ad). **Quitting before the first move** (Q14b); a booster does not count as the first move. **Killing or crashing the app** in a level (D-310): the attempt is stored command by command and **resumes** by replaying its commands with the same run seed and assist level — the kill neither dodges nor causes a fail. |
| **Out of Khinkali** | Wait for the timer, or watch a rewarded ad: **+1 Khinkali per ad, at most 5 per day** (Q36; the day is the device's local calendar day, tracked in the save; shown only below max, from round 1). Starting a round needs ≥ 1 Khinkali; at 0 the player can still browse the map, albums and settings. |
| **+5 moves ad** | Once per attempt, offered on the fail screen (UX may restrict it to near-misses). Never required. A retry is a new attempt with its own offer. |
| **Assist (DDA)** | Help-only, from the per-level fail streak only (R-320..R-329). **It never reads ads, ad flags or any purchase, and no ad reads it** (`assist_reads_ads` = 0). The ad flags are logged for QA only. |
| **Boosters** | Only **Chokha Whip** and **Mountain Wind**, no move cost, **earned only** — no purchase, no currency. Inventory cap 5 each. |
| **Stars** | 1–3 per round from the score thresholds; progress and bragging only, never spendable, never a gate. Assist moves never count towards the leftover bonus, so the assist cannot buy stars. |

## 2. Booster grants (all one-time, none repeatable by replaying)

| source | Whip | Wind |
|---|---|---|
| Tutorial for each booster | 1 | 1 |
| First win of a city's boss round (= city completion) | 1 | 1 |
| Completing a region (extra) | 1 | 1 |

Over the 11 launch cities this is 15 of each (cap 5 means the player must use them; extra grants are lost and the UI says so).

## 3. Flow numbers (`economy_model.py`; assumptions in its header)

Pass rates are the **first-attempt, assist-0, no-ad** bot rates stored in the level files, averaged per band; bands with no measured level use the middle of the level-format range (`~`). 2 min per attempt, 3 Khinkali, +1 per 20 min, +5 ad rescuing 40 % of first losses (an assumption, opt-in).

| scenario | pass rate b/e/m/h/f | attempts / city | fails / city | fails per hour of play | out of Khinkali after | share of time playing once dry | forced wait per city (no ads / +5 ad) |
|---|---|---|---|---|---|---|---|
| casual bot (pessimistic human) | .91 / .88 / .73 / ~.47 / ~.36 | 15.1 | 5.1 | 10.2 | ≈ 25 min | 30 % | 12 min / 0 |
| mixed bot (optimistic human) | 1.00 / 1.00 / .94 / ~.78 / ~.62 | 11.2 | 1.2 | 3.2 | never | 95 % | 0 / 0 |
| human target of the bands | .92 / .88 / .70 / .45 / .40 | 15.2 | 5.2 | 10.3 | ≈ 25 min | 29 % | 14 min / 0 |

**Finding (casual player).** A casual player loses about **10 Khinkali per hour of play** against **3 regenerated**, so a full stock of 3 lasts **about 25 minutes**; after that only about 30 % of wall-clock time is playable if they refuse every ad. Per city (≈ 30 min of play) the shortfall is small — **about one regen interval (12–14 min)** — because the losses cluster in the medium/hard/boss rounds (7–10), not in rounds 1–3. The picture is therefore: *comfortable through the first rounds, tight from the medium rounds on, and a 20-minute pause once per city for a player who plays straight through and never uses an ad.* A typical session (5–10 min, 3–5 attempts) costs 1–2 Khinkali and never runs dry. **This is fair for a first launch but not generous:** if the first playtest shows churn at the first "0 Khinkali" screen, the cheapest data fixes (no code) are `lives.max` 3 → 4, or `regen_minutes` 20 → 15; the 5 a day +1 ads already cover ≈ 100 minutes of forced waiting. The mixed bot shows the other bound: a skilled player never runs dry. Re-run the model after the first playtest with real pass rates (Q-19).

## 4. What protects a new player with no free fails (Q35)

My earlier recommendation was free fails in rounds 1–3; the owner chose no free fails. Consequences and the protections that remain, all data or already-built features:

1. **A new player can fail before round 4.** Measured first-attempt pass rates of Sagarejo 1–3 (assist 0): casual bot .95 / .85 / .93, random bot .79 / .64 / .62. Chance of losing all 3 Khinkali before finishing round 3: **0.8 % at casual skill, 19.7 % at random-bot skill** (a complete beginner is somewhere between; no regen, ads or assist assumed). One in five complete beginners locking themselves out after ≈ 6 minutes is too much for the first session.
2. **Therefore Sagarejo 1–3 get a move buffer** (D-312): 21 → 26, 18 → 20, 20 → 22 moves, re-measured below. This is the *only* lever that helps a beginner without touching rules: the opening board, goals and targets stay the same. The tutorial level also keeps `refill: safe` and the scripted hint, and stays out of the assist (`assist.enabled: false`, S-39).
3. **Safety nets that already exist:** the fail screen's +5 moves ad (round 1 onwards), the +1 Khinkali ad (round 1 onwards, 5 a day), the quit-before-first-move rule (a player who sees a hard board can leave free), and — from round 2 — the assist after two fails on the same level (A1: a friendlier seed; A2: bias and a faster hint; A3: +10 % moves).
4. **UX must say it plainly** (for `ux-ui-designer`/`cultural-lead`): the fail screen leads with the +5 moves offer and shows the Khinkali count; no scary language; the first 0-Khinkali screen shows the timer and the ad as equal choices.

After the buffer (bot sweep, 200 trials per cell, specials on): random bot **.97 / .77 / .86**, casual **1.00 / .94 / .97**, mixed 1.00 / 1.00 / 1.00; the chance of 0 Khinkali before round 4 falls to **2.8 %** at random-bot skill and 0.04 % at casual skill. Is the buffer enough? Yes for the launch: the remaining 2.8 % worst-case beginner has the +5 ad, the +1 ad and a 20-minute timer, and the buffer is data (`moves`) that one playtest can raise or cut. Round 4 onward has **no buffer**: Dusheti 4 and Kaspi 7 style medium rounds run 0.69–0.78 at casual skill, and that is where Khinkali start to run out (section 3).

**Booster tutorials:** Whip at Sagarejo round 4, Wind at round 5 (`tutorial.id` `ftue_whip` / `ftue_wind`, D-320); the level files do not exist yet (M4: Sagarejo 4 and 5 are authored with the launch levels).

## 5. Monetisation and dark-pattern check

- Revenue = **rewarded ads only** (Q2/Q20). No IAP, no coins, no shop, no interstitials, no banners.
- Every ad is opt-in with a visible close; no ad is required to progress; no round, region, recipe or garment is behind an ad.
- The +1 Khinkali ad is **capped at 5 a day** (Q36): generous to players, bounded for the owner. The cap is a data number (`ads.free_life.daily_cap`).
- Flags for the owner: (a) Khinkali waiting is a soft pressure to watch ads — keep timer wording neutral (no countdown red, no guilt text); (b) the assist is **never** tied to ad views or ad refusals (R-327) and the attempt log keeps the ad flags for QA only; (c) the fail screen must not hide the "no, thanks" action; (d) the ad-after-loss rule (a second loss still costs a Khinkali) must be visible before the player watches (say "+5 moves", not "save your Khinkali"); (e) without any purchases ads are the only revenue: expect low ARPU; this is the owner's choice.
