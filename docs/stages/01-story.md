# Stage 1 — User story & triage

**Goal:** turn a GitHub issue into a clear, testable story, and decide how much process it needs.

**Input:** a GitHub issue in the consuming repo (`/factory:story <issue-number>`).
**Output:** `work/<issue>-<slug>/story.md`, `triage.md`, `item.md`; issue labelled with type, track and stage.
**Gate:** agents pass it, unless the story rests on an unconfirmed product decision or the risk check finds real risk; then the user decides.

## Decisions
| Decision | Choice | Why |
|---|---|---|
| Source of work | GitHub issues | One queue. Linear/Notion/Jira will later sync *into* issues, so the factory only ever reads issues. |
| Interview vs draft | Decided per issue by a sufficiency check | Don't interrogate when the issue already says enough; don't guess when it doesn't. |
| Who picks the track | `triage-analyst` agent, from evidence in the code | Size and risk are facts about the codebase, not about the issue text. |
| Who passes the gate | Agents, unless the story rests on an unconfirmed product decision or the risk check finds real risk; then the user | The story is the contract every later stage is checked against, so product decisions stay the user's. Everything else shouldn't wait for them (v0.2). |
| Where artifacts live | In the consuming repo, under `work/` | Versioned with the code; reviewable in the PR. The issue gets a summary comment and labels. |

## Work types
| Type | Meaning | Must be known |
|---|---|---|
| `feature` | New capability | who, problem/goal, desired behaviour, acceptance criteria, out of scope |
| `update` | Change to existing behaviour | current behaviour, desired behaviour, who is affected, acceptance criteria |
| `fix` | Known problem, known remedy (tech debt, cleanup, config) | what is wrong, desired state, why now |
| `bug` | Observed misbehaviour needing investigation | steps to reproduce, expected, actual, environment, impact |

## Sufficiency check
Each required field is rated **present**, **inferable** (we can reasonably assume it; listed as an assumption for the user to confirm) or **missing**.
- Nothing missing → draft straight away; assumptions shown at the gate.
- Anything missing → ask only about the missing fields, at most 5 questions in one batch, then draft.

## Triage rubric
The `triage-analyst` maps the story onto the real code and scores it:

| Factor | 0 | 1 | 2 |
|---|---|---|---|
| Files likely touched | 1–3 | 4–10 | 11+ |
| Packages/apps touched | 1 | 2 | 3+ |
| Layers touched (UI, API, domain, data, infra) | 1 | 2 | 3+ |
| Integration points (external APIs, DB schema, cross-package public API, env/config, events) | 0 | 1 | 2+ |
| Blast radius (code that depends on touched files) | contained | some importers | shared package or many importers |
| Open design questions | none | — | some |

**Score 0–3 → simple track; 4+ → full track.**

**Hard triggers (always full track):** auth/permissions, payments, data migration or schema change, a breaking public API/contract change, CI/CD or infra changes, security-sensitive input handling.

**The designer joins Stage 2** when the story adds or changes screens, flows or user-facing copy.

The analyst returns evidence (file paths, importer counts, integration points), not just a number, so the user can disagree with the facts.
