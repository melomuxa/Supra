# Georgian Match-3 — studio workspace

**Title:** **სუფრა** (*Supra*) — what players see (owner, 2026-12-03). "Tastes & Colors of Georgia" is the internal English working name.
**Language:** **everything the player sees is in Georgian** — no English in the game, no language switch (owner, 2026-12-03).
**Game:** mobile (iOS + Android, portrait) Match-3. A traveller crosses 12 regions of Georgia (43 cities × 10 rounds) collecting recipes and traditional attire to host the Festival of Georgia in Tbilisi. Each region has 6 tiles (3 dishes + 3 attire/cultural items) and one unique obstacle.

**Source of truth:** [`docs/design/owner-spec.md`](docs/design/owner-spec.md) — the owner's game scenario — **plus the owner's later decisions** in the Answered table of [`docs/OPEN_QUESTIONS.md`](docs/OPEN_QUESTIONS.md) (e.g. approved item fixes F1–F4). Together they win over role files and every other doc. How it gets built: [`docs/TECHNICAL_PLAN.md`](docs/TECHNICAL_PLAN.md).

The user is the **product owner**. The main Claude session is the **Team Lead / Producer**: it breaks work into tasks, delegates to the role agents in `.claude/agents/`, reviews what comes back, integrates, and reports to the owner. Role agents do not talk to each other; the Team Lead relays requests between them.

## Pillars
1. **Authenticity** — every dish, garment, ornament and place name is accurate and respectful. The game speaks **only Georgian** to the player.
2. **A satisfying Match-3** — readable, fair, juicy. Genre-standard rules; the theme is the differentiator, not exotic mechanics.
3. **A journey through Georgia** — progress means travelling region by region and collecting recipes and garments.
4. **Small-team realistic** — offline-first, lean backend; cut scope before cutting quality.

## Team
| Agent | Role | Owns |
|---|---|---|
| *(main session)* | Team Lead / Producer | `CLAUDE.md`, roadmap, task breakdown, integration, release calls |
| `game-designer` | Game Designer | `docs/design/` — GDD, match rules, levels, economy |
| `game-developer` | Client Developer | `client/` |
| `backend-developer` | Backend Developer | `backend/`, `docs/tech/` |
| `ux-ui-designer` | UX/UI Designer | `docs/ux/`, UI kit and design tokens |
| `painter` | Painter / 2D Artist | `art/` (except `art/animation/`), `docs/art/art-bible.md`, asset specs |
| `animator` | Animator / VFX | `art/animation/`, `docs/art/motion-spec.md` |
| `qa-tester` | QA Tester | `docs/qa/`, `tests/` |
| `cultural-lead` | Cultural Lead & Writer | `docs/content/` — content bible, all Georgian player-facing text |
| `audio-designer` | Audio Designer | `audio/`, `docs/audio/` |

Added beyond the original request: **game designer** (someone must own rules, levels and economy), **cultural lead** (the theme *is* the product, so accuracy needs an owner) and **audio designer**. Not hired yet: LiveOps/analytics and store/ASO — add after the vertical slice.

## Folder layout
```
.claude/agents/          the role agents
.claude/skills/          project skills the agents use (frontend-design → ux-ui-designer)
docs/PROGRESS.md         status board + session log (Team Lead)
docs/OPEN_QUESTIONS.md   decisions waiting on the owner (Team Lead)
docs/TECHNICAL_PLAN.md   architecture + milestones (Team Lead)
docs/design/   GDD, match rules, level format, economy, decisions.md
docs/ux/       flows, wireframes, UI kit
docs/art/      art bible, asset specs, motion spec
docs/content/  content bible (regions, food, clothing), strings
docs/audio/    audio bible, cue sheet (created in M5)
docs/tech/     tech notes and ADRs (meta layer, mobile builds, ads spike)
docs/qa/       test plan, bugs/, release checklist
client/        Godot project — code owned by game-developer
client/data/   data files owned by the role that tunes them: levels, rules, economy (game-designer) · motion.json (animator) · i18n strings (cultural-lead) · ux/tokens.json (ux-ui-designer)
backend/       services (parked, folder not created — see TECHNICAL_PLAN §7)
art/           source + exported assets (created in M5)
audio/         music, SFX (created in M5)
tests/         cross-cutting / e2e tests (not needed so far: all tests live in client/tests/)
```

## Tech decisions
| Area | Decision | Why |
|---|---|---|
| Engine | **Godot 4.7, GDScript with static typing** — DECIDED by owner 2026-12-03. Installed: 4.7.2 via Homebrew, CLI `godot` (`godot --headless` for tests and exports) | Text-based scenes and headless CLI tests/exports suit an agent-driven team (Unity 6 was the alternative) |
| Platforms | iOS + Android, portrait, one-handed, offline-first | Match-3 is played in short sessions, often with weak signal |
| Backend | **Parked** — the owner's roadmap is offline + rewarded ads. If ever needed: write a new ADR; the 2026-12-03 Firebase draft was deleted 2026-12-05 and stays in git history (`git show 29e1d99:docs/tech/adr-001-backend-approach.md`) | Nothing in M1–M5 needs a server |
| Tests | **GUT 9.7.1**, headless (`godot --headless`) | QA recommendation, `docs/qa/test-strategy.md` |
| Font | **Noto Sans Georgian** + Noto Sans (SIL OFL) — never auto-uppercase Georgian | UX + cultural recommendation |
| Art | 2D; vector-friendly source (SVG) exported to PNG atlases | Crisp at every DPI; agents can author SVG |
| Language | **Georgian only** for every player-facing text; locale fixed to `ka`, no language switch. English is used only inside the team (docs, code, the `en` reference column of the string table, never shown) | Owner decision 2026-12-03 |

## What the agents can and cannot produce
They produce code, data, docs, specs, SVG art, procedural placeholders and scripts. They **cannot** paint raster illustrations, compose or record music, hand-key complex character animation, or test on physical devices. For those, the agent writes a production-ready brief (and a placeholder), and the owner decides who makes the final asset (human artist, musician, or a generative tool).

## Working rules (every agent)
1. Read this file and the docs relevant to your task before starting. Write only inside the folders you own; need a change elsewhere → ask the Team Lead in your report.
2. Decisions that others depend on are written down: ADRs in `docs/tech/`, design decisions in `docs/design/decisions.md` (decision · why · alternatives).
3. Numbers and text live in data files (levels, economy, motion timings, strings) — never hardcoded.
4. Cultural content passes through `cultural-lead`. Anything not verified is marked `UNVERIFIED` and needs native review by the owner before shipping.
5. Placeholder assets are named with a `PLACEHOLDER_` prefix until final.
6. Done = it works, it's tested or testable by QA, others can find what they need, no unmarked placeholders.
7. No paid services, accounts or spending without the owner's OK. No secrets in the repo.
8. Maps show Georgia within its internationally recognized borders (including Abkhazia and the Tskhinvali region). Content decisions that touch them go to the owner.
9. **Report back** in ≤200 words: what you did · files changed · decisions made · open questions/blockers · suggested next step.

## Team Lead rules (set by the owner, 2026-12-03)

### Model and effort for every delegated task
The Team Lead picks the **cheapest model and effort that will do the task well** and passes both explicitly on every task (this overrides the role file's default model). The goal is to stay inside usage limits.

| Task type | Model | Effort |
|---|---|---|
| Mechanical: copy decisions between docs, rename/move files, update string tables, formatting, simple checks | haiku | low |
| Standard: specs, docs, research summaries, UX/HTML, SVG art, test cases, reviews | sonnet | medium |
| Hard: core match-3 logic and architecture, backend security and purchases, hard bugs, final Georgian-language copy | opus | high |
| `xhigh` / `max` | only when the owner asks | |

Usage savers:
- Briefs name the exact files to read and write — no open-ended exploration.
- One agent per batch of related small tasks, not one agent per tiny task.
- Run agents in parallel only when the tasks are independent and the speed matters.
- Reports ≤ 200 words. The Team Lead reviews with diffs and targeted reads, not full re-reads.
- Never repeat research that already exists in `docs/`.

### Documentation after every work session
At the end of each session (or wave of agent work) the Team Lead updates:
- `docs/PROGRESS.md` — status board + dated session log (what was done, by which role, model/effort used, decisions, next steps).
- `docs/OPEN_QUESTIONS.md` — decisions waiting on the owner, each with a recommendation.
- `docs/TECHNICAL_PLAN.md` — architecture, modules and milestones; written once the owner's game structure is in, updated whenever the plan changes.
- Any other doc whose status changed.

## Roadmap
The owner's five phases, plus release prep — details, tasks and exit criteria in [`docs/TECHNICAL_PLAN.md`](docs/TECHNICAL_PLAN.md) §7:
- **M0 Kickoff** — team, engine, first docs ✅ (2026-12-03)
- **M1 Core gameplay** with placeholder shapes (owner phase 1) ✅ (2026-12-04)
- **M2 Specials and regional obstacles** (owner phase 2) ✅ (2026-12-04)
- **M3 Golden Khinkali lives and progress saving** (owner phase 3) ✅ built (2026-12-05); waiting on the owner's phone test
- **M4 Map of Georgia and the launch levels** (owner phase 4) — next
- **M5 Art, audio and rewarded ads** (owner phase 5)
- **M6 Release preparation**
- **M7 Region updates** after launch

**Launch scope (owner):** the first 3 regions — Kakheti, Kartli, Mtskheta-Mtianeti (11 cities, ~110 levels). The other 9 regions come as updates.

Regions, cities, tiles and obstacles: owner spec §2. Researched in depth so far: Kakheti, Adjara, Svaneti (`docs/content/regions/`). Alcohol-related items are under review — `docs/OPEN_QUESTIONS.md` Q1.
