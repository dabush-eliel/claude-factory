---
name: solution
description: Stage 2 of the factory. Turns an approved story into one agreed solution (UX/UI, approach, trade-offs, rough S/M/L estimate) by running the product-manager, designer and architect agents, then passes the gate on a risk check or escalates to the user on the GitHub issue. Use when the user says "/factory:solution N", "design the solution for issue N", "continue issue N" after Stage 1, or to resume after replying to a factory:needs-you comment.
---
# Stage 2 — Solution

Turn `story.md` into `solution.md`: one solution that the product manager, designer and architect agree on, checked against real production facts. Agents pass the gate; the user is asked only when the risk check finds real risk. Design: `docs/stages/02-solution.md` in the claude-factory repo.

## Inputs
- An issue number (ask for one if not given). The repo needs a GitHub remote and an authenticated `gh`.
- `work/<N>-<slug>/` with `item.md`, `story.md`, `triage.md` from Stage 1.
- `.claude/factory/profile.md`.

## Steps

### 1. Load
- Find `work/<N>-*/`. If it doesn't exist, stop: Stage 1 hasn't run (`/factory:story <N>`).
- The story gate has passed when `story.md`'s Gate section says `Verdict: passed` and `item.md`'s **Current stage** is `solution` or later. If not, stop and say so. If **Current stage** is past `solution`, ask whether to redo Stage 2.
- Read `.claude/factory/profile.md`. If it's missing, or **Stage** is still a placeholder (anything other than `prototype`, `beta` or `live`), stop and tell the user to run `/factory:factory-setup`. Never guess the product stage or whether there are production users.
- **Sent back by Stage 3.** When **Current stage** is `solution` and the last Decisions log row has Stage `design` and a Decision starting `conflict:`, the engineer found that the solution can't be built as agreed. Count the `design` rows whose Decision starts `conflict:`:
  - **One:** set `solution.md`'s Gate to `Verdict: changes needed`, then go to step 4, giving the proposers and the architect the conflict (the row, and the conflict sections of `design.md`) as extra input. The rounds start again at 1, and the risk check runs again in step 7.
  - **A second one:** don't redo the solution again. Escalate (step 8, needs-you) using [templates/escalation.md](templates/escalation.md), replacing the table with the engineer's position (from `design.md`), the architect's (from `solution.md` sections 5 and 6), and one question for the user.

### 2. Resume after an escalation
```bash
gh issue view <N> --json labels,comments
```
The item is resuming when **any** of these holds: the issue has the `factory:needs-you` label, `solution.md`'s Gate says `Verdict: waiting`, or the last Decisions log row in `item.md` is `escalated`. A missing label alone never means "start over". Otherwise go to step 3.
- Find the latest comment containing `<!-- factory:needs-you stage=solution -->`, and the user's comments after it.
- No reply yet: tell the user the issue is still waiting on them, link the comment, and stop. Never post a second escalation.
- For each answer: add a row to `item.md`'s **Decisions log** (date, `solution`, the decision, the user, their reason). If the answer says **always**, append it to the profile's **Standing rules** as `- <rule> — <date>, from #<N>`.
- Update `solution.md` with the answers: apply the side the user chose, and mark each concern they settled in section 8 as `overridden by <user>, <date>`.
- Leave the `factory:needs-you` label on; it's removed only at the gate (step 8), after the new state is written.
- Then continue:
  - The answers change the solution → go to step 4 with them as extra input to the proposers.
  - The escalation was an agent disagreement (the risk check never ran) → go to step 7.
  - The escalation came from the risk check, and the answers settle every item → go to step 8 and pass.

### 3. Read the track
From `item.md`: **Track** (simple or full) and whether the designer joins Stage 2 (Stage 1's UI flag).

### 4. Propose
- Run `factory:product-manager` with the paths to `story.md`, `triage.md` and the profile.
- If the designer joins, run `factory:designer` **in parallel** with the same inputs, on both tracks.
- Keep both outputs; they're merged in step 7.

### 5. Assess
Run `factory:architect` with the proposal, the UX (if any), the story, triage and profile, in mode `full` or `light` (simple track).

### 6. Agree
- If the assessment has **blocking** concerns, run the proposer(s) again with their last output and the concerns, then the architect again.
- At most **3 rounds** in total (round 1 is steps 4–5).
- If blocking concerns remain after round 3, don't run the risk checker. Write `solution.md` with the open concerns, then escalate (step 8, needs-you) using [templates/escalation.md](templates/escalation.md), replacing the table with each side's position and one question for the user.

### 7. Write and check
- Write `work/<N>-<slug>/solution.md` from [templates/solution.md](templates/solution.md), merging the proposal, UX and assessment. Notes (non-blocking concerns) go in section 8.
- Run `factory:risk-checker` with the path to `solution.md`, stage `solution`, issue `<N>`, and the path to `item.md` (its Decisions log holds the user's earlier answers). Keep its report in the work folder as `risk-solution.md`.

### 8. Gate
**Pass** (risk check is `pass`, or the user's answers settled every item it raised):
- Fill in the Gate section: `Verdict: passed`, `Passed by: agents` (or the user, if they answered).
- If the issue has the `factory:needs-you` label, remove it now: `gh issue edit <N> --remove-label factory:needs-you`.
- In `item.md`: **Current stage** becomes `design` (full track) or `task-plan` (simple track). Mark Stage 2 `done` in the Stages table and add a Decisions log row.
- Sync the issue:
  ```bash
  gh issue edit <N> --remove-label stage:solution --add-label stage:<design|task-plan>
  gh issue comment <N> --body-file <summary-file>
  ```
  The summary (written to a temp file first) holds the solution in 3–5 lines, the chosen option, the estimate total, and the path to `solution.md`.

**Needs you** (risk check is `needs-you`, or agents disagree after 3 rounds):
- Write the comment from [templates/escalation.md](templates/escalation.md) to a temp file, then:
  ```bash
  gh issue comment <N> --body-file <escalation-file>
  gh issue edit <N> --add-label factory:needs-you
  ```
- Set the Gate section to `Verdict: waiting` with a link to the comment, and add a Decisions log row (`escalated`).
- Tell the user in one line that the issue is waiting for them, with the link. Stop.

If a label is missing, create it with `gh label create`, or tell the user to run `/factory:factory-setup`.

## Output
`solution.md` and `risk-solution.md` in the work folder, an updated `item.md`, and the issue labels and comments.

## Quality checklist (before the gate)
- [ ] Every acceptance criterion has a "how it's met"
- [ ] System fit cites files that exist
- [ ] No blocking concern is open
- [ ] Every number in the estimate and the data section has a source
- [ ] No file-level design; that's Stage 3
- [ ] The designer ran if, and only if, the UI flag is set

## Failure modes to avoid
- Guessing the profile, or treating "unknown" production users as "none".
- Escalating again something the user already answered, or posting a second escalation while one is waiting.
- Editing the story's acceptance criteria. If the solution can't meet one, that's a needs-you item.
- Writing file-level design here.
- Passing the gate with a blocking concern still open, or looping past 3 rounds.
