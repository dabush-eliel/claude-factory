---
name: tech-design
description: Stage 3 of the factory, full track only. Turns an agreed solution into a file-level implementation design (files to change, exact interfaces, data changes, tests, rollout and rollback) by running the engineer agent, checks the design for completeness, and hands the item to design review. Use when the user says "/factory:tech-design N", "design issue N", "write the tech design for issue N", or "continue issue N" after Stage 2 has passed.
---
# Stage 3 — Tech design

Turn `solution.md` into `design.md`: a design exact enough that a smaller model can build it in Stage 6 without guessing. The engineer agent writes it and checks it against the real code; this skill checks that nothing is missing. The user isn't asked anything here: the design's risk check runs at the end of Stage 4, because the design may still change in review. Design: `docs/stages/03-tech-design.md` in the claude-factory repo.

## Inputs
- An issue number (ask for one if not given). The repo needs a GitHub remote and an authenticated `gh`.
- `work/<N>-<slug>/` with `item.md`, `story.md`, `triage.md` and `solution.md`.
- `.claude/factory/profile.md`.

## Steps

### 1. Load
- Find `work/<N>-*/`. If it doesn't exist, stop: Stage 1 hasn't run (`/factory:story <N>`).
- The solution gate has passed when `solution.md`'s Gate section says `Verdict: passed`. If not, stop and say so (`/factory:solution <N>`).
- Read **Current stage** in `item.md`:
  - `design`: continue.
  - `task-plan` on the simple track: say "Stage 3 is skipped on the simple track; the next stage is the task plan", and stop. Write nothing.
  - Past `design`: ask whether to redo Stage 3. If yes, continue.
  - Anything else: stop and name the stage the item is in.
- Read `.claude/factory/profile.md`. If it's missing, or **Stage** is still a placeholder (anything other than `prototype`, `beta` or `live`), stop and tell the user to run `/factory:factory-setup`.
- If `design.md` already exists with `Verdict: draft`, an earlier run was interrupted. Keep the draft, read its **Rounds** value, and go to step 3.

### 2. Design
- Record the state of the working tree before the run:
  ```bash
  git status --porcelain > <before-file>
  ```
  The tree may already have the user's own uncommitted changes. That's fine: only a difference counts.
- Run `factory:engineer` in mode `design`, with the paths to `solution.md`, `story.md`, `triage.md`, `item.md` and the profile.
- **After every engineer run** (here and in step 3), run `git status --porcelain` again and compare it with the recorded one, ignoring `work/`. If anything else changed, stop: list the changed files and ask the user whether to keep or discard them. The skill never discards them itself.
- If the engineer returned a Conflict document, go to step 4.
- Write the Design document into [templates/design.md](templates/design.md) as `work/<N>-<slug>/design.md`: sections 1–15 from the engineer, **Rounds** `1/3`, and the Gate with `Verdict: draft`.

### 3. Check completeness
Check the draft against the quality checklist below. For "every change path exists", test each path (`test -e <path>`).
- Nothing missing: go to step 5.
- Something missing, and fewer than 3 rounds done: run `factory:engineer` in mode `revise`, with the same paths, the path to the draft, and the list of gaps. Record the working tree before the run and compare it after, as in step 2. If the engineer returns a Conflict document, go to step 4. Otherwise write the answer over the draft, add 1 to **Rounds**, and check again.
- Something still missing after 3 rounds: move each remaining gap into section 14 (Open questions) for the Stage 4 reviewers. Mark it **blocking** when it is a data change without an undo or a backup, so Stage 4 can't pass with it open. Then go to step 5.

### 4. Conflict with the solution
This applies when the engineer returns a Conflict document in any round: the solution can't be built as agreed, because it contradicts the code, the data or a profile constraint. Don't write a design around it, and don't ask the user: this goes back to Stage 2.
- Replace `design.md` with a stub: section 1 (Summary), the Conflict document's four sections, and the Gate with `Verdict: changes needed`. Keep no other section, so a half-design can't be mistaken for the agreed one.
- In `item.md`, add a Decisions log row whose Decision starts with `conflict:`, and set **Current stage** to `solution`:
  ```
  | <date> | design | conflict: <the conflict in one line> | engineer | <evidence: files, query results> |
  ```
- Sync the issue:
  ```bash
  gh issue edit <N> --remove-label stage:design --add-label stage:solution
  gh issue comment <N> --body-file <conflict-file>
  ```
  The comment (written to a temp file first) holds the conflict, its evidence, and the path to `design.md`.
- Tell the user to run `/factory:solution <N>`, which redoes the solution with the conflict as input. Stop.

### 5. Write and hand off
- Fill in the Gate section of `design.md`: tick the checklist items that hold, `Verdict: passed`, `Passed by: agents (completeness)`. Gaps left after 3 rounds stay unticked and are listed in section 14.
- In `item.md`: **Current stage** becomes `design-review`, and a Decisions log row is added. Mark Stage 3 `done` in the Stages table; add the row `| 3 | Tech design | design.md | done |` if it's missing (items created before this stage existed don't have it).
- Sync the issue:
  ```bash
  gh issue edit <N> --remove-label stage:design --add-label stage:design-review
  gh issue comment <N> --body-file <summary-file>
  ```
  The summary (written to a temp file first) holds the files to change, data changes (yes/no), the rollout in one line, the open questions, and the path to `design.md`.
- Tell the user the next step is `/factory:design-review <N>`.

If a label is missing, create it with `gh label create`, or tell the user to run `/factory:factory-setup`.

## Output
`design.md` in the work folder, an updated `item.md`, and the issue's label and summary comment.

## Quality checklist (the completeness check)
- [ ] Every section is filled in or `N/A — <why>`
- [ ] Every acceptance criterion has at least one named test
- [ ] Every "change" path exists; every "new" path fits the repo's layout
- [ ] Every new or changed public interface has an exact signature or shape
- [ ] A data change has forward SQL, an undo, a backup, and row counts with a source (or "no production data available")
- [ ] Every Stage 2 note (solution section 8) is addressed in Decisions
- [ ] No function bodies, except an algorithm the signature and tests don't determine

## Failure modes to avoid
- Writing a design around a solution that can't be built, instead of sending it back.
- Discarding or reverting files in the working tree. Only the user decides that.
- Asking the user anything other than "redo Stage 3?" and "keep or discard these files?". Product questions go in section 14; the risk check and any escalation belong to Stage 4.
- Passing the engineer's whole last output back as text instead of the path to the draft.
- Looping past 3 rounds, or passing with a blocking gap that isn't listed in section 14.
- Function bodies in the design. Stage 6 writes them, test first.
