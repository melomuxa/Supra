# Bug process

Owner: `qa-tester`. Bugs live in this folder as `NNN-short-kebab-title.md`, created from `TEMPLATE.md`.
Evidence goes in `evidence/NNN/` next to them. Role agents do not talk to each other: QA files the bug here and
lists it in the report to the Team Lead, who routes it to the owning role.

## Numbering and naming
- `NNN` is a zero-padded 3-digit counter, next number = highest in this folder + 1. Never reuse or renumber.
- Title is kebab-case, specific: `007-cascade-skips-refill-in-column-0.md`, not `007-bug.md`.
- One defect per file. If two symptoms share one cause, file one bug and cross-reference.
- Before filing, search this folder and the index below for duplicates.

## Severity (how bad is the defect; set by QA)

| Level | Definition | Examples |
|---|---|---|
| **S1** | **Crash, data loss, or money.** The game crashes or hangs, progress or purchases are lost or corrupted, a player is charged wrongly or not delivered what they paid for, or credited twice. Also: a security or privacy leak. | crash on launch; save wiped after kill during write; consumable purchase not delivered or delivered twice; account deletion does not delete |
| **S2** | **Blocks progress.** The player cannot continue or complete the intended path, with no reasonable way round. | unwinnable level; soft-lock (dead board with no shuffle); dialog cannot be dismissed; level cannot be unlocked; sync stuck forever |
| **S3** | **Wrong, but there is a workaround.** Behaviour contradicts the spec, but the player can continue. | wrong score for a rule; text overflows but is readable; booster combo gives the wrong result; missing tooltip |
| **S4** | **Cosmetic.** No effect on play or understanding. | one-pixel misalignment; placeholder icon in a minor screen; animation timing slightly off |

Rules for choosing a level:
- If in doubt between two levels, pick the higher (worse) and say why. The Team Lead can lower it.
- Frequency does not change severity; it changes priority.
- A crash that only occurs in a debug or QA build is S3 until reproduced on a release build, unless it hides a release problem.
- A missing Georgian glyph (tofu) in primary UI is S3; in a button the player needs to proceed it is S2 (the player cannot read the action).
- Culturally inaccurate or sensitive content (wrong dish, garment, name, map borders) is filed with `component: content`; severity S3 by default, **S2 for anything that must not ship** (e.g. a map not showing Georgia within its internationally recognised borders, CLAUDE.md rule 8). Routed to `cultural-lead` and the owner.

## Priority (when it gets fixed; proposed by QA, decided by the Team Lead)

| Priority | Meaning | Typical severities |
|---|---|---|
| **P1** | Fix before the next build goes to any tester, or before the current milestone can be accepted. Blocks testing or a release gate. | all S1, most S2 |
| **P2** | Fix within the current phase, and always before the release candidate. | S2 with a narrow path, most S3 |
| **P3** | Backlog. May ship (with a recorded waiver in `release-checklist.md`) or be deferred to a later phase. | S3 with a good workaround, S4 |

Severity and priority are independent: an S4 typo in the store listing can be P1 on release day; an S2 in a feature not shipping in v0 can be P3.
Release gate (see `release-checklist.md`): **zero open S1 and S2**, S3 only with a written waiver, S4 at the Team Lead's discretion.

## Lifecycle

```
            +---------------------- reopened <-----------------------+
            v                                                        |
 open --> fixed --> verified (by QA) --> closed
   |
   +--> needs-info --> open
   +--> cannot-reproduce
   +--> duplicate (of NNN)
   +--> wontfix (Team Lead decision, reason recorded)
```

| Status | Meaning | Who sets it |
|---|---|---|
| `open` | Reported with reproduction steps and evidence. | QA |
| `needs-info` | Cannot be acted on; question recorded in History. | Developer/QA |
| `fixed` | A change exists in a named commit or build. The developer fills the "Fix" section. **Not yet trusted.** | Owning role (via Team Lead) |
| `verified` | **QA re-ran the original steps on a build containing the fix**, plus adjacent areas, and filled the "Verification" section. If a device was unavailable, the bug stays `fixed` and the verification table says what was not tested. | **QA only** |
| `closed` | Verified, a regression test (automated or a named manual test case) covers it, and the fix is in the integration branch / a tagged build. | QA |
| `reopened` | Verification failed, or the bug came back. Keeps its number; History records why. | QA |
| `cannot-reproduce` | QA and the developer could not reproduce on the stated build. Kept for 2 builds, then closed if it does not reappear. | QA |
| `duplicate` | Same root cause as `duplicate_of`. | QA |
| `wontfix` | Valid but deliberately not fixed. Needs a Team Lead decision and reason in History. S1/S2 cannot be `wontfix` without an owner decision. | Team Lead |

Rules:
- **Only QA moves a bug to `verified` or `closed`.** "Fixed" is a claim; "verified" is evidence.
- Every `closed` bug leaves a regression test behind, or a stated reason why that is impossible.
- Re-test on the same class of device that showed the bug; say which. Physical-device-only bugs stay `fixed` until a device run-sheet comes back.
- Edit the History table on every status change (date, who, what).

## Evidence conventions
- Screenshots: PNG, with device name and language visible if relevant. Videos: short (under 60 s), linked rather than committed if large.
- Logic bugs: attach a **replay file** (seed + moves). It is the best possible repro.
- Logs: trim to the relevant 50-100 lines, remove tokens, emails and any personal data. No secrets in the repo.
- Saves attached to a bug must contain test data only.

## Index

| ID | Title | Severity | Priority | Component | Status | Owner |
|---|---|---|---|---|---|---|
| 001 | QA tests not in the default GUT config | S4 | P3 | build | closed 2026-12-05 | game-developer |
| 002 | Cheer text low contrast over the board | S4 | P3 | ui | open | game-developer |
| 003 | gurjaani.03 / sighnaghi.02 slightly off their difficulty band | S4 | P3 | level-data | verified (re-tested with specials on, 2026-12-04; no automated check) | game-designer |
| 004 | Level list does not scroll when a drag starts on a button | S4 | P3 | ui | open | game-developer |
| 005 | kartli.kaspi.07 mixed bot 0.87 vs band >= 0.90 | S4 | P3 | level-data | fixed (seed 2076, mixed 0.93; QA to re-verify) | game-designer |
| 006 | Placeholder Grapevine overlay drawn as a cross | S2 | P1 | content | verified (code + test; not on device; close after a device or Simulator look) | game-developer |
| 007 | HUD shows obstacle goals as bare numbers, no icon | S4 | P3 | ui | open | game-developer |
| 008 | Ad-life daily cap exceeded after clock forward then back (single day slot) | S4 | P3 | ads | wontfix (accepted by Team Lead; exposure is per round trip) | game-developer |
| 009 | Regen frozen for the size of a clock correction after a loss | S3 | P2 | economy | closed 2026-12-05 (headless; device clock pass is run-sheet case 11) | game-developer |
| 010 | Late / duplicated rewarded-ad callbacks report reward not applied | S3 | P3 | ads | closed 2026-12-05 (headless; real SDK re-check in M5) | game-developer |
| 011 | Stored attempt has no level-data fingerprint | S3 | P2 | save | closed 2026-12-05 | game-developer |
| 012 | Meta loaders raise script errors on null / wrong-typed leaves | S3 | P3 | save | closed 2026-12-05 (1742 mutated loads) | game-developer |
| 013 | Extra large text: unwrapped Khinkali countdown widens list and pause popup, Settings gear off-screen | S3 | P2 | ui | fixed 2026-12-05 (layout audit passes; Simulator re-check pending) | game-developer |
| 014 | HUD level title truncated at normal text (round number hidden) | S3 | P3 | ui | fixed 2026-12-05 (layout audit passes; Simulator re-check pending) | game-developer |
| 015 | Dropped-attempt toast uses the generic error text | S4 | P3 | ui/content | open (needs a Georgian string, M4; pending note in test_qa_m3_ui.gd) | game-developer + cultural-lead |
| 016 | Tall popups not clamped: buttons off-screen on small phones / xlarge; booster bar in home band | S3 | P2 | ui | fixed 2026-12-05 (layout audit passes; Simulator re-check pending) | game-developer |
| 017 | Level list top bar under the Dynamic Island | S3 | P2 | ui | verified (layout; Simulator/device re-check pending) | game-developer |
| 018 | Screenshot mode --notch not applied to the first list screenshot | S4 | P3 | tools | fixed 2026-12-05 (layout audit passes; Simulator re-check pending) | game-developer |
