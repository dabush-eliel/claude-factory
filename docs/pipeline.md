# The pipeline (v0.2 design)

Every work item is a **GitHub issue** in a consuming repo. Each stage is a **skill** (the procedure, run in the user's Claude session) that calls **agents** (the roles), writes an **artifact** to `work/<issue>-<slug>/`, and ends with a **gate**.

## Stages
| # | Stage | What it settles | Artifact | Skill | Agents | Status |
|---|---|---|---|---|---|---|
| 0 | Intake (signals) | New issues from production: errors, usage, feedback | GitHub issue with evidence | `intake` | `signal-analyst` | ⏳ |
| 1 | Story & triage | The user's pain, goal, acceptance criteria; the track | `story.md`, `triage.md` | `story` | `triage-analyst` | ✅ v0.2 |
| 2 | Solution | One agreed solution: UX/UI, approach, trade-offs, rough end-to-end estimate | `solution.md` | `solution` | `product-manager`, `designer`*, `architect` | ✅ v0.2, awaiting a dry run |
| 3 | Tech design | Implementation detail: code, APIs, migrations, tests, compatibility, security, monitoring, rollout/rollback, infra, seed data | `design.md` | `tech-design` | `engineer` (domain-specific variants later) | 📝 design approved with changes ([03-tech-design.md](stages/03-tech-design.md)), to build |
| 4 | Design review | Design matches the requirements and the real system; better-fitting patterns | `design-review.md` | `design-review` | `design-reviewer` ×2 | ⏳ |
| 5 | Task plan | Tasks and sub-tasks by file and conflict; which run in parallel | `tasks.md` | `task-plan` | `engineer` (the design's owner) | ⏳ |
| 6 | Build | Code with tests, TDD first | code + `build-log.md` | `build` | `implementer` (smaller model) | ⏳ |
| 7 | PR review | A detailed PR, reviewed | PR + `review.md` | `pr-review` | `code-reviewer` ×1, ×2 for large changes | ⏳ |
| 8 | Deploy | Release through CI/CD | `release.md` | `deploy` | — (to design) | ⏳ |

\* `designer` joins only when the story adds or changes screens, flows or user-facing copy (Stage 1's UI flag).

## Tracks
- **Simple:** story → solution (light: PM + architect in one pass, one option, one-line estimate) → task plan → build → PR review.
- **Full:** every stage from 1 to 8.

Triage picks the track as in v0.1. Its hard triggers still force the full track.

## How a stage runs
- The stage skill runs the agents and passes drafts between them, so any back-and-forth ("PM proposes, architect pushes back") is a loop inside the skill. The skill runs in the user's session, so it can talk to the user and holds the gate in one place.
- Loops have a cap (3 rounds). If the agents still disagree, it escalates to the user with each side's position.
- Reviewer and analyst agents can't write files. Agents that need production data use `disallowedTools: Write, Edit, NotebookEdit` instead of a `tools` list, so they inherit the session's data tools (MCP servers). Read-only access to those is enforced by the agent's instructions, the profile's read-only credentials and the session's permission prompts. Only `implementer` writes code.

## Gates: agents approve, the user is the exception
Each gate is passed by the stage's agents. Before passing, the skill runs a **risk check** based on facts, not on a fixed list. Stage 3 is the exception: its gate is a completeness check, and the design's risk check runs once, at the end of Stage 4, because the design may still change in review.
1. Read the product profile (below).
2. Look at the real state, read-only: are there production users, what data the change touches (row counts, shapes), which migrations or data fixes it needs, and what current users would notice.
3. Decide: **pass**, or **needs you**.

**Pass**: the change is small, or spelled out in the issue, or straightforward, or the facts show nobody can be hurt (for example, a breaking change with no production users).

**Needs you**: the facts show real risk to current users or their data. The skill posts **one comment on the issue** listing each item, why it needs the user, the evidence (files, snippets, screenshots, query results) and the exact question. The work waits for the user's reply.

The user's answer is recorded in `item.md`'s decisions log. If it's a standing instruction ("always check X first"), it's also added to the profile, so the same thing isn't asked again.

Stage 1 changes with this: the story passes without the user unless it rests on an assumption that is a product decision. *(My call.)*

## Product profile
`.claude/factory/profile.md` in the consuming repo, created by `/factory:factory-setup` and kept current. Every agent reads it. *(Location: my call.)*
- **Product stage**: prototype, beta or live, and what that means for risk here.
- **Environments**: which exist, and how to tell whether there are production users.
- **Data access, read-only**: how agents may query the database, analytics (PostHog), errors (Sentry) and logs. Agents never write to production.
- **Constraints**: budget, deadlines, capacity, current priorities. The architect uses these in Stage 2.
- **Standing rules**: instructions the user has given at past escalations.

## Production data in every stage
The profile's data sources are open to the roles that plan, not only to intake:
- **PM**: usage and behaviour (how many users use the flow, where they drop off), to judge impact and priority.
- **Architect and engineer**: data volumes, traffic and error rates, to plan migrations, rollout and monitoring.
- **Risk check**: users affected, from the same sources.

## Stage 0: intake (to design after Stage 2)
Agents watch PostHog, Sentry and logs, and file GitHub issues for new errors, regressions, usage drops and feedback. Each issue records the **current state** when it was filed: counts, affected users, trends, links to traces and replays. They feed the same queue as human-written issues, labelled `source:signals`. PostHog's own Signals scouts already scan a project and report findings, so intake may reuse them rather than build its own watchers.

The PM's product dashboards (usage, behaviour, funnels) are also intake: findings there become issues.

## State
- `work/<issue>-<slug>/item.md` is the source of truth: type, track, current stage, decisions log.
- The GitHub issue mirrors it with `type:*`, `track:*`, `stage:*` labels, a summary comment per stage, and the needs-you comments.

## Approaches considered
| Question | Options | Picked | Why |
|---|---|---|---|
| Who orchestrates the roles | (a) stage skills calling agents; (b) one orchestrator agent; (c) hooks | (a) | The skill runs in the user's session, so it can ask them questions and owns the gate; a nested orchestrator agent can't talk to the user. Hooks can't make judgments. |
| When the user steps in | (a) a fixed list of risky things; (b) a fact-based risk check | (b), user's choice | The same change is risky in a live product and harmless in a demo. |
| Where escalations go | (a) a GitHub issue comment; (b) a review web page; (c) Slack/push | (a) now | Work already lives there, and the user can read it anywhere. (b) and (c) later. |
| Where the factory runs | (a) the user's Claude session; (b) the cloud (GitHub Actions) | (a) now | Escalations are rare, so waiting for the laptop is fine. (b) is in the backlog. |

## Changes from v0.1
- The UI/UX review stage is removed; the designer helps write the solution instead.
- New: Stage 0 intake, Stage 5 task plan, the product profile, and the fact-based risk check.
- The human tech-approval gate is replaced by agent review plus escalation.
- Stage 2 is renamed from "spec" to "solution". Stage 3 tech design is now the detailed spec.

## Next
1. Write the Stage 3 build plan in `docs/superpowers/plans/`, carry it out (Native, on `main`), then delete the plan.
2. Design Stage 4 (design review) the same way. Until it's built, a full-track item stops at `design-review`.
3. Deferred by the user (2026-12-09): the first dry run in `tutorials` (`~/dev/tutorials`) — `/factory:factory-setup`, then `/factory:story` and `/factory:solution` on a real issue (`claude --plugin-dir ~/dev/ai-agents/claude-factory/plugins/factory`). The repo has no issues yet, so one has to be written first.

## Known gaps (v0.2, deferred)
- `scripts/check-plugin.sh`: a missing folder prints OK; misses YAML `[...]` tool lists, `NotebookEdit`/`MultiEdit` in `tools`, quotes and CRLF, `%20`, angle-bracket and titled links, and links inside code fences.
- `solution/templates/escalation.md` says "everything else passed" in the disagreement case; the risk check has no "not run" value.
- Stale wording: `story/SKILL.md` line 7, and `.claude/rules/authoring-claude-assets.md` (still requires `tools` and the old gate vocabulary).
- `item.md`'s Stages table isn't set to in progress or waiting while Stage 2 runs.
- No migration note for v0.1 items and labels.
- The story gate doesn't point straight to `/factory:factory-setup` when the profile is missing.
- The read-only note above names MCP tools but not Bash.

## Backlog
- A cloud runner, so work continues while the laptop is closed.
- A review page across repos; Slack and phone notifications.
- Domain-specific design skills: frontend, data, API, mobile, ML.
- Linear, Notion and Jira synced into GitHub issues.
- `/factory:run <issue>`, which moves an item through the stages and stops only at escalations.
