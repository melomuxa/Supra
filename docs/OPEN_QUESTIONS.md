# Open questions for the owner

Each question has a recommendation, so "OK" is a valid answer. **Needed by** = the milestone in [TECHNICAL_PLAN.md](TECHNICAL_PLAN.md) that is blocked without it. Numbers never change; answered questions move to the bottom.

## Owner actions
| # | Action | Needed by |
|---|---|---|
| T1 | Create a **private GitHub repo** for the game and send the Team Lead its URL. The workflow file is ready (`.github/workflows/tests.yml`); nothing is pushed without your OK. | M1 |
| T3 | To test on **Android**: install **Android Studio** (free; gives the SDK + emulator) and a JDK 17 — say OK and the Team Lead sets up the Android preset and runs it (`docs/tech/mobile-builds.md`). Optional until M3. | M3 |

## Still open
| # | Question | Raised by | Recommendation | Needed by |
|---|---|---|---|---|
| Q39 | **Chili Pepper Barrier** (Samegrelo, post-launch): approve the designer's proposal? 6–8 line summary in `docs/design/m2-specs.md` §4.1 (burns adjacent tiles every 3 moves, with a one-turn warning; reuses crate/lock code). Q24 says you review before it is built. | designer | **Yes** — nothing is built before you say so | M7 (before the Samegrelo update) |
| Q40 | **Sea Wave** (Adjara, post-launch): approve the proposal in `docs/design/m2-specs.md` §4.2 (tiles on a marked path shift every 3 moves; arrows and a ghost preview show where they go; fully deterministic)? | designer | **Yes** | M7 |
| Q41 | **Difficulty assist (Q33)**: add a Settings switch "assist off" (default on)? Assist levels A0–A3 start after 2/3/5 fails of the same level (extra help only; never harder; never tied to ads). Spec: `docs/design/m2-specs.md` §3. | designer | **Yes** — a player who wants no help can turn it off | M3 |
| Q42 | **Boss hosts for Kartli (a potter) and Mtskheta-Mtianeti (a Khevsur elder)** — the designer's examples in `docs/design/m2-specs.md` §1.4; Kakheti keeps the Tamada (a host, never shown drinking). Cultural lead must check both characters and the Georgian names before any art or text. | designer | **Approve as working ideas**; the cultural lead verifies | M4 |
| Q43 | **Levels are tuned for the specials-ON build** (the bot clears the 10 Kakheti levels 84–95% of the time with specials on, only 43–77% with them off). The Team Lead turned the specials/boosters/blockers flags on in M2, so this is the shipping setup. Tell us if you want the plain M1 game kept playable. | designer | **Yes, tune for specials on** (it is the real game) | M2 |
| Q38 | **Stars (1–3) on the win screen** — your spec doesn't mention them; the M1 build shows them (by score). Keep? | Team Lead | **Keep** — genre standard, gives a reason to replay; no rewards tied to them for now | M2 |
| Q34 | **Special + special combos** (incl. the Falcon's) aren't in your spec; the designer used the genre-standard table (`docs/design/match-rules.md` §8). Review it? | designer | Review once M2 makes them playable — easier to judge by playing | M2 |
| Q35 | Free fails in the first rounds (no Khinkali lost while the player is learning)? | designer | **Yes for the first city (Sagarejo)** | M3 |
| Q36 | Daily cap on the "+1 Khinkali" rewarded ad? | designer | **Up to 5 per day** | M5 |
| Q37 | When does an album item unlock — on finishing a city, or on first collecting that tile? | designer | **On finishing the city** that features it | M4 |
| Q27 | Music & sound: commission Georgian musicians, a licensed library, or both? | audio | Library SFX + commissioned short folk-inspired themes | M4 |
| Q22 | Who proofreads Georgian text and checks the UNVERIFIED items (~54 facts, 14 spellings; clothing is weakest; Samsonia 2005 on Adjarian dress needs a Georgian reader)? | cultural | You or a native reviewer you pick | M5 |
| Q5 | Support iPad / Android tablets? | QA | **Yes, by scaling** — UX has a tablet layout | M5 |
| Q1-age | Target audience: general audience, not "made for kids"? | QA, UX | **General audience**, not a children's-category app | M5 |
| Q16 | Which store markets, and in which language is the **store listing**? The game itself is Georgian only; the map shows Georgia's full borders and Abkhazia is a playable region (in a later update). | cultural | Decide before release; risks in `docs/content/sensitivities.md` | M6 |
| Q10 | Analytics and crash reporting (e.g. GameAnalytics, free, official Godot SDK)? | backend, QA | Decide at M6; nothing added before | M6 |

## Parked (backend parked — nothing in the owner roadmap needs it)
| # | Question | Raised by |
|---|---|---|
| Q7 | Create a Firebase project (Blaze plan, $10 budget alert)? | backend |
| Q8 | Android sign-in: Play Games Services or Sign in with Google? | backend |
| Q9 | Transfer code enough to move progress iOS ↔ Android? | backend |
| Q11 | Legal entity / data controller; lawyer review of `docs/tech/data-and-privacy.md` §8 — **comes back at M6** for the privacy policy. | backend |

## Answered
| # | Question | Answer | Date |
|---|---|---|---|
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
