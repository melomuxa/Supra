---
id: 008
title: "Daily cap of +1 Khinkali ads (Q36, 5/day) can be exceeded for one calendar day when the clock goes to the next day and back (LivesService keeps one day slot)"
status: wontfix
severity: S4
priority: P3
component: ads
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [Q36, docs/tech/meta-layer.md, INT-F10]
---

# 008: Ad-life daily cap exceeded after clock forward then back

## Build and environment
| Field | Value |
|---|---|
| Game version / build number | n/a (no UI yet), meta layer wave A |
| Commit / tag | 5295ae3 + uncommitted worktree `claude/start-wave-10447f` (client/src/meta/lives_service.gd) |
| Godot version / export template | 4.7.2, GUT 9.7.1 |
| Export preset | headless |
| Platform | desktop macOS (logic only) |
| Language | n/a |
| Network | n/a |
| Account / save state | fresh |
| Seed and level | n/a |

## Reproducibility
Deterministic, 1 of 1. First seen in build: wave A. Regression? no.

## Steps to reproduce
1. `ls := LivesService.new(EconomyConfig.load_default())`, day D = `20000 * 86400`.
2. Three ad lives on day D (`lives = 0`, `regen_anchor_ts = now`, `add_life_from_ad(D + 10 + i)`): granted 3.
3. One ad life with the clock on day D+1 (`D + 86400 + 10`): granted (counter slot becomes D+1, count 1).
4. Clock back to day D: ask 6 more ad lives at `D + 20 + i`.

Automated: `client/tests/qa/test_qa_m3_meta.gd::test_E_ad_cap_per_day_when_clock_goes_forward_then_back` (reports `pending` until fixed).

## Expected result
At most 5 ad lives while the clock reads day D (economy.json `daily_cap` 5 per `local_calendar_day`; meta-layer.md "a clock moved back never resets the counter").

## Actual result
7 ad lives were granted while the clock read day D (3 + 4). `ads_used_today(now)` returns the stored count of the LATER day (1) for any `now` on an earlier day, so day D is never counted again.

## Evidence
- Test output: `KNOWN DEFECT 008: ads granted while the clock read day D = 7 (cap 5)`.
- Code: `lives_service.gd` `ads_used_today`: `ad_count if _day(now) <= ad_day else 0`; `add_life_from_ad` increments the single `ad_count`.

## Impact and workaround
Only reachable by manipulating the device clock (forward then back). Forward manipulation alone already refills the Khinkali and resets the counter (accepted limitation, E1), so the marginal exploit is nil today. Matters only if a server clock is added later, or for a stricter reading of "5 per day".
Workaround: none needed now.

## Suspected cause (optional, hypothesis)
One `(ad_day, ad_count)` slot instead of a small per-day map.

## Severity and priority rationale
S4: no extra reachable benefit beyond the accepted forward-clock limitation. P3.
Proposed rule: keep the last 2-3 `(day, count)` pairs, or on a back-step use `max(count of stored day, ...)`: count is per day number, never reset by moving to another day and back.

---
## Fix (filled by the developer)
| Field | Value |
|---|---|
| Fixed by | not fixed: ACCEPTED by Team Lead ruling 2026-12-05 (offline game, lives are not sold; same exposure as the accepted forward-clock refill X1; revisit with a server time check if a backend is ever built; `docs/tech/meta-layer.md` Accepted limitations) |
| Commit / build containing the fix | n/a |
| What was changed | the test now asserts the accepted behaviour and its bound |
| Regression test added (path) | `tests/qa/test_qa_m3_meta.gd::test_E_ad_cap_per_day_when_clock_goes_forward_then_back`, `tests/qa/test_qa_m3_retest.gd::test_008_accepted_exposure_per_round_trip_and_normal_cap_without_a_trip` |

## Verification (filled by QA only)
| Field | Value |
|---|---|
| Verified on build | worktree `claude/start-wave-10447f`, 5295ae3 + uncommitted |
| Date | 2026-12-05 |
| Device(s) / environment | Godot 4.7.2 headless |
| Steps re-run exactly as written above | yes: 7 ad lives granted on day D (3 + 4), as documented |
| Result | ACCEPTED, behaviour confirmed. Correction to the ruling's wording: the exposure is one extra partial cap PER clock round trip (3 round trips = 12 extra ad lives), not one in total. Without a clock trip the cap of 5 holds. Each extra ad needs a lost Khinkali (below max) and a rewarded ad, so the cost to the owner is a few extra ad impressions, which is revenue, not a loss. |
| Adjacent areas re-tested | cap survives clock back within the day / before the day / 40 days (unchanged, pass) |
| Not tested (and why, e.g. no physical device available) | n/a |

## Regression coverage (filled by QA before closing)
`test_qa_m3_meta.gd::test_E_ad_cap_per_day_when_clock_goes_forward_then_back` (turns into a hard assertion when fixed).

## History
| Date | Who | Change |
|---|---|---|
| 2026-12-05 | qa-tester | opened |
| 2026-12-05 | qa-tester | closed as accepted (wontfix) per Team Lead ruling; test asserts the accepted behaviour; per-round-trip exposure noted |
