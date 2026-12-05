# Open questions for the owner

Each question has a recommendation, so "OK" is a valid answer. **Needed by** = the milestone in [TECHNICAL_PLAN.md](TECHNICAL_PLAN.md) that is blocked without it. Numbers never change; answered questions move to the bottom.

## Owner actions
| # | Action | Needed by |
|---|---|---|
| T3 | To test on **Android**: install **Android Studio** (free; gives the SDK + emulator) and a JDK 17 — say OK and the Team Lead sets up the Android preset and runs it (`docs/tech/mobile-builds.md`). (Owner, 2026-12-04: **later, before M3 ends**.) **REMINDER 2026-12-05: M3 is built, so this is now due** — it can also wait until the start of M5 if you prefer, but nothing Android has been tested yet. | M3 → M5 |
| T4 | To put the game on **your own iPhone** (run-sheet `docs/qa/m3-device-runsheet.md`): pick a **bundle id** (a name nobody else uses, e.g. `ge.<yourname>.supra`; the placeholder is `ge.supra.dev`) and sign in with your **Apple ID in Xcode** (a free account works for 7-day test builds; the paid Apple Developer account is only needed for TestFlight / the store). Say OK and the Team Lead prepares the device preset. | phone test |
| T5 | **Proofread the new Georgian strings** (~10 min): `docs/content/proofreading-m3.md` — 23 new strings; the assist-switch label **მცირე დახმარება** and `ui.khinkali.count_label`, `ui.ad.left_today` are the ones the cultural lead is least sure of (Q22). | before M5 |

## Still open
| # | Question | Raised by | Recommendation | Needed by |
|---|---|---|---|---|
| Q16 | Which store markets, and in which language is the **store listing**? The game itself is Georgian only; the map shows Georgia's full borders and Abkhazia is a playable region (in a later update). | cultural | Decide before release; risks in `docs/content/sensitivities.md` (Owner, 2026-12-04: **decide before M6**.) | M6 |
| Q44 | A **second loss in the same round after you watched the +5-moves ad** costs a Golden Khinkali too (the designer's D-313: a fail is a fail, the ad only gives one extra chance). OK? | designer | **Yes, keep** — matches the owner spec (a Khinkali is lost on every failed round). Built that way now. | M3 (default applied) |
| Q45 | **Is the Khinkali economy too tight?** With Q35 (no free fails) and +1 per 20 min, the casual bot loses ~10 Khinkali per hour and is out after ~25 min (the +5-moves and +1-Khinkali ads soften it; the first Sagarejo rounds got a move buffer). The bot is not a human (Q-19 in `decisions.md`). | designer / Team Lead | **Keep as is until your phone playtest.** If it feels harsh, the levers are data only: `regen_minutes` (20 → 15), max Khinkali (3 → 5), ads per day (5), the buffer on early rounds. | M4 playtest |

## Decided by the Team Lead in M3 — silence means OK, tell me if you disagree
| # | Decision | Why | Where |
|---|---|---|---|
| L1 | **A killed or crashed app mid-level is not a fail.** Every move is autosaved; reopening resumes the same board by replaying the moves. If an app update changes the level, the round ends as a free quit. | Killing the app must neither dodge a loss nor cause one (phone calls, battery, OS eviction). | D-310; `docs/tech/meta-layer.md` |
| L2 | **Clock tricks:** a clock moved *backwards* never gives a Khinkali and never freezes the timer for long; a clock moved *forward* refills Khinkali (cannot be detected offline) — **accepted**, because lives are not sold and the game has no server. The daily ad cap uses the local calendar day. | Offline game, no purchases; a server time check would need the parked backend. | `docs/tech/meta-layer.md` accepted limitations |
| L3 | **Save failed (disk full, read-only)** → no new round starts until a save works, so a fail cannot be dodged. | Fairness over convenience in a rare case. | meta-layer UI contract |
| L4 | **Fail popup in two steps** (offer the +5-moves ad, then show the result and the lost Khinkali); **no Retry in the pause popup**; leaving a started round asks for confirmation. | The cost must be read before it happens; the owner spec has no Restart. | `docs/ux/m3-screens.md` |
| L5 | **The boss-host check (Q42) moves to M4**, together with the Kartli and Mtskheta-Mtianeti research. | No art or text uses the hosts before M4/M5. | PROGRESS |
| L6 | **OS backup of the save file** (iCloud / Android Auto Backup could restore an old save and refill Khinkali): decide before **M6** — recommendation: exclude the save from backups. | Only matters on a device; cloud sync is parked. | QA exploit X8 |

## Parked (backend parked — nothing in the owner roadmap needs it)
| # | Question | Raised by |
|---|---|---|
| Q7 | Create a Firebase project (Blaze plan, $10 budget alert)? | backend |
| Q8 | Android sign-in: Play Games Services or Sign in with Google? | backend |
| Q9 | Transfer code enough to move progress iOS ↔ Android? | backend |
| Q11 | Legal entity / data controller; lawyer review for the privacy policy, store privacy labels and the age rating — **comes back at M6**. The 2026-12-03 draft (`git show 29e1d99:docs/tech/data-and-privacy.md`, deleted 2026-12-05 with the parked backend docs) has the GDPR, children and store-disclosure research; reuse its sections 4–6 and 8, rewritten for an offline game with ads. | backend |

## Answered
| # | Question | Answer | Date |
|---|---|---|---|
| Q38 | Stars (1–3) on the win screen | **Keep** — no rewards tied to stars for now | 2026-12-04 |
| Q43 | Levels tuned for the specials-ON build | **Yes** — specials on is the shipping game; levels are balanced for it | 2026-12-04 |
| Q34 | Special + special combo table | **Keep as is** (`match-rules.md` §8); strengths can still be tuned from playtests | 2026-12-04 |
| Q41 | Difficulty-assist switch | **Yes** — Settings switch "assist off", default on (assist A0–A3, `m2-specs.md` §3) | 2026-12-04 |
| Q39 | Chili Pepper Barrier design (Samegrelo, post-launch) | **Approved** (`m2-specs.md` §4.1); built only in the Samegrelo update | 2026-12-04 |
| Q40 | Sea Wave design (Adjara, post-launch) | **Approved** (`m2-specs.md` §4.2); built only in the Adjara update | 2026-12-04 |
| Q42 | Boss hosts for Kartli (potter) and Mtskheta-Mtianeti (Khevsur elder) | **Approved as working ideas**; the cultural lead verifies characters and Georgian names before any art or text | 2026-12-04 |
| Q35 | Free fails in the first city | **No — lives count from the start** (a Khinkali is lost on every failed round, as in the spec). *Differs from the designer's recommendation: the M3 economy and tutorial must not assume free fails.* | 2026-12-04 |
| Q36 | Daily cap on the "+1 Khinkali" rewarded ad | **Up to 5 per day** (a data number) | 2026-12-04 |
| Q37 | When an album item unlocks | **On finishing the city** that features it | 2026-12-04 |
| Q5 | iPad / Android tablets | **Yes, by scaling** | 2026-12-04 |
| Q1-age | Target audience | **General audience**, not a children's-category app | 2026-12-04 |
| Q27 | Music and sound | **Library SFX + commissioned short folk-inspired themes** | 2026-12-04 |
| Q22 | Who proofreads Georgian text and UNVERIFIED facts | **The owner** reviews them before M5; the cultural lead prepares a checklist | 2026-12-04 |
| Q10 | Analytics and crash reporting | **Decide at M6**; nothing added before | 2026-12-04 |
| T1 | GitHub repo | Created by the owner: https://github.com/melomuxa/Supra.git. Pushed 2026-12-04: `main` (M1) and `claude/simulator-installed-72736e` (M2 and later). CI (`.github/workflows/tests.yml`) runs on every push. | 2026-12-04 |
| A1 | Engine | Godot 4 | 2026-12-03 |
| A2 | Install Godot via Homebrew | Yes — 4.7.2 installed | 2026-12-03 |
| A3 | Local git repo | Yes — initialised, nothing committed | 2026-12-03 |
| T2 | Install Xcode | Done — Xcode 27.2 + iOS 27.2 simulator; the game runs in the iPhone 18 Pro simulator (see `docs/tech/mobile-builds.md`) | 2026-12-04 |
| Q2 | Ads | **Rewarded ads only**: +1 Golden Khinkali when out; +5 moves once per round (owner spec §5) | 2026-12-03 |
| Q3 | Abkhazia and the map | **Abkhazia is a playable region** with 4 cities (owner spec §2.10); map uses internationally recognised borders | 2026-12-03 |
| Q14 | Lives | **3 Golden Khinkali**, −1 only on fail, +1 per 20 min, timer runs while closed (owner spec §5) | 2026-12-03 |
| Q18 | Dagger in the outfits | **Kept** — Dagger is a Kartli attire tile (owner spec §2.2) | 2026-12-03 |
| Q20 | Purchases | **None** — ads only, no in-app purchases (assumed from the spec; tell us if you want purchases) | 2026-12-03 |
| Q4 | Dress-up character | **Obsolete** — the spec has no dress-up screen | 2026-12-03 |
| Q1 | Alcohol items | **Keep Qvevri, Kantsi and Tamada as cultural objects, never shown with wine or drinking. Replace the Wine goblet** (Imereti) — cultural lead proposes. Run the free IARC age-rating questionnaire early. | 2026-12-03 |
| Q14b | Quitting a level | **Free before the first move; after it, it counts as a fail** (−1 Golden Khinkali) | 2026-12-03 |
| Q15 | Board size | **Max 8 columns × 9 rows** | 2026-12-03 |
| Q23 | Getting Chokha Whip / Mountain Wind | **Earned only** — city completion, boss wins, one free at each tutorial. **No currency.** | 2026-12-03 |
| Q29 | "Dagger" name clash | **Rename the 4-in-a-row special**; the Kartli tile stays "Dagger". Designer + cultural lead propose the new name for approval. | 2026-12-03 |
| Q24 | Chili Pepper & Sea Wave rules | **Team Lead's proposals** (Chili: burns adjacent tiles every 3 moves; Sea Wave: tiles on a marked path shift every 3 moves, with arrows). Designer details them; **owner reviews before they're built**. Both come after launch. | 2026-12-03 |
| Q28 | "Krimanchuli horn" | **Cultural lead confirms and proposes a replacement** Gurian item for approval | 2026-12-03 |
| Q21 | Georgian register | **Informal შენ** | 2026-12-03 |
| Q6 | Minimum OS | **iOS 16, Android 9** | 2026-12-03 |
| Q12 | Code hosting | **Private GitHub repo + GitHub Actions** running the headless tests (owner creates the repo — action T1) | 2026-12-03 |
| Q13 | Real-phone testing | **Owner's own phones**, with QA checklists; no paid device farms before release prep | 2026-12-03 |
| Q17 | Region spelling | **Adjara** everywhere | 2026-12-03 |
| Q30 | Launch scope | **3 regions first** — Kakheti, Kartli, Mtskheta-Mtianeti (~110 levels); the other 9 as updates | 2026-12-03 |
| Q25 | Boss hosts | **One per region (12)**, a different order in each city | 2026-12-03 |
| Q26 | Final art production | **Mix**: an illustrator sets the style with key pieces; the rest AI-tool-assisted and cleaned up. Details by M3. | 2026-12-03 |
| Q19 | Collection album | **Yes** — a simple album page per region (3 dishes + 3 attire items, with a short fact each) | 2026-12-03 |
| Q31 | Georgian game title | **სუფრა** (Supra) — the owner's own choice over the 3 proposals | 2026-12-03 |
| Q29b | Name of the 4-in-a-row special | **ისარი** (Arrow) | 2026-12-03 |
| F1 | Mtskheta-Mtianeti tile "Kalti cheese" | **Replaced by დამბალხაჭო** (dambalkhacho) — Kalti is Tushetian (Kakheti) | 2026-12-03 |
| F2 | Imereti "Wine goblet" | **Replaced by კეცი** (ketsi, clay baking dish) | 2026-12-03 |
| F3 | Guria "Krimanchuli horn" | **Replaced by ლელოს ბურთი** (Lelo ball) — krimanchuli is a singing voice | 2026-12-03 |
| F4 | Samtskhe-Javakheti city "Vardzia" | **Replaced by Aspindza**; Vardzia becomes its landmark | 2026-12-03 |
| Q33 | Dynamic difficulty (DDA) | **Yes — help-only assist** with the TECHNICAL_PLAN §2a guardrails (never harder, never tied to ads, capped, replayable) | 2026-12-03 |
| Q32 | Display language | **Georgian only** — every text the player sees; no English option or language switch. English stays only inside the team (docs, code, reference column). | 2026-12-03 |
