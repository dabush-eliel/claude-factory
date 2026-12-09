# Stage 3 — Tech design

**Goal:** turn the agreed solution into an implementation design exact enough that a smaller model can build it in Stage 6 without guessing: which files change, the signatures and shapes between them, the data changes, the tests, and how the change is shipped, watched and undone.

**Input:** `solution.md`, `story.md`, `triage.md`, `.claude/factory/profile.md`, the code, production data (read-only, from the profile's sources), and the output of local commands that change no data.
**Output:** `work/<issue>-<slug>/design.md`.
**Gate:** a completeness check by the skill. The risk check runs once, at the end of Stage 4, because the design may still change in review.
**Track:** full only. The simple track goes from solution to task plan.

The solution says *how* at the product and system level. The design says *how* at the file level. It does not write function bodies: Stage 6 does, with TDD.

## Approaches considered
| Question | Options | Picked | Why |
|---|---|---|---|
| Stage 3 and Stage 4 | (a) two skills, `tech-design` and `design-review`; (b) one skill running design and review in a loop | (a) | The labels already have both stages; the written design survives a failed or repeated review; the review is a second opinion, so it runs on its own. Costs one extra command per item until `/factory:run`. |
| Can the engineer try things | (a) read-only, nothing run; (b) local commands that change no data; (c) a dev database and staging calls | (b), user's choice; tests may use a throwaway local test database | Checks the design against reality (tests, types, migration SQL) without side effects anywhere. |
| One engineer or domain engineers | (a) one `engineer` now; (b) frontend/data/API/mobile/ML engineers now | (a) | Domain variants are on the backlog. Every concern is a section of `design.md`, so the generalist can't skip one silently, and a domain engineer can replace it later without changing the template. |

## Role
| Agent | Responsible for | Uses |
|---|---|---|
| `engineer` | The design and its revisions (Stage 4 will call it with the reviewers' findings). The Stage 5 task plan is added when that stage is designed. | Solution, story, triage, profile, code, production data, local commands |

- `disallowedTools: Write, Edit, NotebookEdit`, so it inherits Bash and the session's data tools. It returns the design as markdown; the skill writes `design.md`.
- No `model` override: design is judgment work and runs on the session's model. Only `implementer` uses a smaller one.
- **Finding the commands:** from the repo itself (`package.json` scripts, `CLAUDE.md`, the Makefile, CI files). The profile gets no new section. Each command run goes in **Verified**. *(My call.)*
- **Enforcement:** the agent's instructions plus the session's permission prompts, like every other agent. No guard hook: a plugin hook would also bind `implementer`, and agent-level hooks are ignored for plugin agents. *(My call.)*
- **Commands it may run:** ones that change no data and no tracked file: the test suite (including tests that write to a throwaway local test database, reset on every run — user's choice), typecheck, lint, a build to a temp folder, printing a migration's SQL (diff or dry run), reading package metadata.
- **Commands it may not run:** anything that writes to any other database (dev, staging or production), writes or generates tracked files, installs packages, changes git state (branches, commits, stash), or calls a remote service other than the profile's read-only data sources. When unsure, it doesn't run the command and marks that claim **unverified**.

## Procedure
1. **Load.**
   - Stop if `work/<N>-*/` doesn't exist.
   - Stop if the solution gate hasn't passed (`solution.md` Gate `Verdict: passed`).
   - Stop if `item.md`'s **Current stage** isn't `design`. When it's `task-plan` on the simple track, say Stage 3 is skipped. When it's past `design`, ask whether to redo Stage 3.
   - Stop if the profile is missing or its Stage is a placeholder, as in Stage 2.
2. **Design.** Run `engineer` with the paths to `solution.md`, `story.md`, `triage.md`, `item.md` and the profile.
3. **Check completeness** (the skill, against the checklist below). If something is missing, run the engineer again with its last output and the list of gaps. At most 3 rounds; after that, keep what remains as gaps in **Open questions** for Stage 4.
4. **Conflict with the solution.** If the engineer finds the solution can't be built as agreed (it contradicts the code, the data or a profile constraint), don't write a design around it:
   - record the conflict, with evidence, in the Decisions log;
   - set **Current stage** back to `solution`, and move the label from `stage:design` to `stage:solution`;
   - set `design.md`'s Gate to `Verdict: changes needed`, with the conflict;
   - tell the user to run `/factory:solution <N>`.

   This is a loop between agents, not an escalation: the user isn't asked anything. It needs a change to the solution skill, built with this stage *(my call)*: when Current stage is `solution` and the last Decisions log row is a Stage 3 conflict, Stage 2 redoes the solution with the conflict as extra input to the proposers and the architect, resets its Gate, and runs the risk check again. **Cap:** if the same item comes back from Stage 3 a second time, Stage 2 doesn't redo it: it escalates to the user (needs-you) with the engineer's and the architect's positions.
5. **Write and hand off.**
   - Write `design.md` from its template.
   - In `item.md`, mark Stage 3 `done`, set **Current stage** to `design-review`, and add a Decisions log row.
   - `gh issue edit <N> --remove-label stage:design --add-label stage:design-review`, then post a summary comment: files to change, data changes (yes/no), rollout in one line, the open questions, and the path to `design.md`.
   - Tell the user the next step is `/factory:design-review <N>`.

## `design.md` sections
Every section is filled in or marked `N/A — <why>`. Empty is never allowed.
1. **Summary:** the design in 3–5 lines; links to the solution and story.
2. **Changes by file:** a table of path, new/change/delete, and what changes. Paths marked "change" must exist.
3. **Interfaces:** exact signatures of new or changed public functions and types; API endpoints with request, response and error shapes; events. Code blocks for signatures and shapes only, no bodies.
4. **Data:** schema changes (DDL or ORM model); migrations (forward SQL, how it's undone, whether it's reversible, rows affected and run time from production data); backfills; the backup taken before the migration and how to restore it.
5. **Tests:** for each acceptance criterion, the test names, their level (unit, integration, e2e) and the key assertions; fixtures.
6. **Compatibility:** what existing callers, clients, stored data and URLs keep working; deprecations.
7. **Security:** authentication and permissions, input validation, secrets, personal data.
8. **Monitoring:** logs, metrics, Sentry errors, PostHog events, alerts; how we'll know in production that it works.
9. **Rollout and rollback:** flags, deploy order (e.g. migrate, then code), the steps to undo, a kill switch.
10. **Infra and environments:** config and env vars per environment, infrastructure changes.
11. **Seed and dev data:** what local, preview and test environments need to show the feature.
12. **UX and DX:** where each screen state from the solution lives; scripts, docs and tooling developers need.
13. **Decisions:** technical choices with the alternatives and why; how each Stage 2 note (solution §8) is handled.
14. **Open questions:** for the Stage 4 reviewers; product-level ones are marked so the risk check sees them.
15. **Verified:** each command run, and its result; claims that couldn't be checked, marked unverified.
16. **Gate.**

## Quality checklist (the completeness check)
- [ ] Every section is filled in or `N/A — <why>`.
- [ ] Every acceptance criterion has at least one named test.
- [ ] Every "change" path exists; every "new" path fits the repo's layout.
- [ ] Every new or changed public interface has an exact signature or shape.
- [ ] A data change has forward SQL, an undo, a backup, and row counts with a source (or "no production data available").
- [ ] Every Stage 2 note is addressed in Decisions.
- [ ] No function bodies, except an algorithm the signature and tests don't determine.

## Gate
The skill passes the gate when the checklist is complete, or the gaps left after 3 rounds are listed in Open questions, marked **blocking** when they are a data change without an undo or a backup, so Stage 4 can't pass with them open. `changes needed` is used only for a conflict with the solution (step 4). Gate section: checklist, `Verdict: passed | changes needed`, `Passed by: agents (completeness)`. The risk check and any needs-you escalation belong to Stage 4.

## Backlog
- Domain engineers (frontend, data, API, mobile, ML): the skill picks one from triage's layers, with the same template.
- A disposable dev database or preview environment, so the engineer can actually run migrations while designing.
