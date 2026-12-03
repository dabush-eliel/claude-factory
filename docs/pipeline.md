# The pipeline

Every work item starts as a **GitHub issue** in a consuming repo. Each stage is a **skill** (the procedure) plus **agents** (the roles), produces an **artifact** in `work/<issue>-<slug>/`, and ends with a **gate**.

## Tracks
Stage 1 triage picks the track from evidence in the code (see `stages/01-story.md`).

**Simple:** `story → spec (light) → build → review`

**Full:**
```
story → spec → UI/UX review* → tech design → tech review & approval → build → review & verification → deploy
               (*if UI involved)              (human approval gate)   (incl. integration + tests)   (CI/CD)
```

## Stages
| # | Stage | Artifact | Skill | Agents | Status |
|---|---|---|---|---|---|
| 1 | Story & triage | `story.md`, `triage.md` | `story` | `triage-analyst` | ✅ v0.1, awaiting a dry run |
| 2 | Spec | `spec.md` | — | — | 🔜 next |
| 3 | UI/UX review | `ux-review.md` | — | — | ⏳ |
| 4 | Tech design | `design.md` | — | — | ⏳ |
| 5 | Tech review & approval | `design-review.md` | — | — | ⏳ |
| 6 | Build (incl. integration + tests) | code + `build-log.md` | — | — | ⏳ |
| 7 | Review & verification | `review.md` | — | — | ⏳ |
| 8 | Deploy (CI/CD) | pipeline run + `release.md` | — | — | ⏳ |

Supporting: `factory-setup` installs rules, issue templates, labels and `work/` into a consuming repo.

## State
- `work/<issue>-<slug>/item.md` is the source of truth: type, track, current stage, decisions log.
- The GitHub issue mirrors it with `type:*`, `track:*` and `stage:*` labels plus a summary comment per stage.

## Backlog (later)
- Sync Linear / Notion / Jira → GitHub issues.
- An orchestrator (`/factory:run <issue>`) that moves an item through the stages and stops at each gate.
