# Stage 3 (Tech Design) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the `tech-design` skill and the `engineer` agent, so a full-track item with a passed solution gets a `design.md` and moves to `design-review`.

**Architecture:** The skill runs in the user's session, calls `factory:engineer` (which can't write files), writes what it returns to `design.md`, and checks it for completeness in a loop of at most 3 rounds. A solution that can't be built is sent back to Stage 2, which needs a small change to the `solution` skill.

**Tech Stack:** Markdown assets (skills, agents, templates), bash contract tests (`scripts/test-contracts.sh`), `gh`.

**Spec:** `docs/stages/03-tech-design.md`. Read it before any task; this plan doesn't repeat it.

## Global Constraints

- Every asset follows `.claude/rules/authoring-claude-assets.md`, except that agents needing production data use `disallowedTools: Write, Edit, NotebookEdit` instead of `tools` (see `docs/pipeline.md`, "How a stage runs").
- The engineer has no `model` override.
- Item stage names and labels, exactly: `solution`, `design`, `design-review`, `task-plan`; labels `stage:<name>`.
- Gate verdicts in `design.md`, exactly: `Verdict: draft`, `Verdict: passed`, `Verdict: changes needed`.
- Loop cap: 3 rounds.
- Tests are contract lines in `scripts/test-contracts.sh`, using its `has`, `lacks` and `step` helpers. Paths there are relative to `plugins/factory`.
- After every task: `scripts/check-plugin.sh plugins/factory` prints `OK` and `scripts/test-contracts.sh` prints `PASS`.
- Commit only when the user has asked for commits in the executing session.

## Review Focus

Each line is pinned by a contract in the task named.

1. **The working tree is already dirty before the engineer runs.** Expected: the skill compares before and after; it doesn't demand a clean tree and doesn't blame the user's own changes. (Task 3)
2. **The session was interrupted and `design.md` exists with `Verdict: draft`.** Expected: the skill continues from the draft at the completeness check; it doesn't start over. (Task 3)
3. **The engineer reports the conflict in round 2 or 3, not round 1.** Expected: the same conflict path, whichever round. (Task 3)
4. **The item was created before Stage 3 existed, so `item.md` has no Stage 3 row.** Expected: the skill adds the row. (Task 3)
5. **`/factory:tech-design` is run on a simple-track item.** Expected: it says Stage 3 is skipped and names `task-plan` as the next stage; it writes nothing. (Task 3)

---

### Task 1: `engineer` agent

**Files:**
- Create: `plugins/factory/agents/engineer.md`
- Test: `scripts/test-contracts.sh`

**Interfaces:**
- Produces, for Task 3:
  - Invoked as `factory:engineer` with a **mode**:
    - `design`: paths to `solution.md`, `story.md`, `triage.md`, `item.md`, the profile.
    - `revise`: the same paths, the path to the draft `design.md`, and a list of gaps or findings. Returns the whole design again, revised.
  - Returns exactly one of two markdown documents:
    - `# Design — #<issue>`, followed by sections 1–15 of the spec's "`design.md` sections", with those numbers and names as `## N. <Name>` headings. No Gate section: the skill adds it.
    - `# Conflict — #<issue>`, with `## What the solution says`, `## What contradicts it`, `## Evidence`, `## What would resolve it`.

- [ ] **Step 1: Add the failing contracts** to `scripts/test-contracts.sh`, before the last line:

```bash
E=agents/engineer.md
# Inherits data tools; can't write files; runs on the session's model.
has $E "disallowedTools: Write, Edit, NotebookEdit"
lacks $E "model:"
# Two outputs: a design, or a conflict with the solution.
has $E "# Design — #<issue>"
has $E "# Conflict — #<issue>"
# Claims it couldn't check are marked, and every command it ran is listed.
has $E "unverified"
has $E "## 15. Verified"
# Commands that are never run.
has $E "installs packages"
has $E "changes git state"
```

- [ ] **Step 2: Run** `scripts/test-contracts.sh`. Expected: `FAIL agents/engineer.md: missing: …` for each `has` line (grep also reports the missing file).

- [ ] **Step 3: Write `plugins/factory/agents/engineer.md`**, with the same layout as `agents/architect.md` (frontmatter, role, the `disallowedTools` note, Input, Constraints, Procedure, Output, Definition of done):
  - `description`: says it writes and revises the Stage 3 implementation design, and that `/factory:tech-design` calls it (and Stage 4 with reviewers' findings).
  - Constraints: copy the spec's two lists, "Commands it may run" and "Commands it may not run", word for word; "When unsure, it doesn't run the command and marks that claim **unverified**"; no function bodies, except an algorithm the signature and tests don't determine; every section filled in or `N/A — <why>`.
  - Procedure: read the inputs → find the commands from the repo (`package.json` scripts, `CLAUDE.md`, the Makefile, CI files) → map the changes by file → interfaces → data, with row counts from the profile's sources or "no production data available" → tests per acceptance criterion → the remaining sections → run the allowed checks and record each in Verified. If the solution contradicts the code, the data or a profile constraint, return the Conflict document instead, in any mode.
  - Definition of done: the spec's quality checklist, as statements.

- [ ] **Step 4: Run** `scripts/check-plugin.sh plugins/factory && scripts/test-contracts.sh`. Expected: `OK`, then `PASS`.

- [ ] **Step 5: Commit** `feat(tech-design): add the engineer agent`.

### Task 2: `design.md` template

**Files:**
- Create: `plugins/factory/skills/tech-design/templates/design.md`
- Test: `scripts/test-contracts.sh`

**Interfaces:**
- Consumes: the section numbers and names from Task 1.
- Produces, for Task 3: the template path `templates/design.md`; section `## 16. Gate` holding the checklist and the lines `- **Verdict:** draft | passed | changes needed` and `- **Passed by:** agents (completeness)`.

- [ ] **Step 1: Add the failing contracts:**

```bash
D=skills/tech-design/templates/design.md
# All 16 sections, in the spec's order.
for h in "## 1. Summary" "## 2. Changes by file" "## 3. Interfaces" "## 4. Data" "## 5. Tests" "## 6. Compatibility" "## 7. Security" "## 8. Monitoring" "## 9. Rollout and rollback" "## 10. Infra and environments" "## 11. Seed and dev data" "## 12. UX and DX" "## 13. Decisions" "## 14. Open questions" "## 15. Verified" "## 16. Gate"; do has $D "$h"; done
has $D "**Verdict:** draft | passed | changes needed"
has $D "**Passed by:** agents (completeness)"
# The risk check belongs to Stage 4.
lacks $D "Risk check"
```

- [ ] **Step 2: Run** `scripts/test-contracts.sh`. Expected: `FAIL` lines for the template.

- [ ] **Step 3: Write the template**, in the style of `skills/solution/templates/solution.md`: a title `# Design — <Title> (#<issue>)`, a header line with `**Rounds:** <n>/3` and links to `solution.md` and `story.md`, then the 16 sections. Tables where the spec names columns:
  - §2: `Path | new / change / delete | What changes`
  - §5: `# | Criterion | Test | Level | Key assertions`
  - §13: `Decision | Alternatives | Why`, then `Stage 2 note | How it's handled`
  - §14: `# | Question | For | blocking?`
  - §15: `Command | Result`, then an "Unverified" list
  - §16: the spec's quality checklist as checkboxes, then the two lines above.

- [ ] **Step 4: Run** both scripts. Expected: `OK`, `PASS`.

- [ ] **Step 5: Commit** `feat(tech-design): add the design.md template`.

### Task 3: `tech-design` skill

**Files:**
- Create: `plugins/factory/skills/tech-design/SKILL.md`
- Modify: `plugins/factory/skills/story/templates/item.md` (Stages table)
- Test: `scripts/test-contracts.sh`

**Interfaces:**
- Consumes: Task 1's modes and two return documents; Task 2's template.
- Produces, for Task 4: on a conflict, a Decisions log row in `item.md` with Stage `design` and a Decision that starts with `conflict:`:
  `| <date> | design | conflict: <one line> | engineer | <evidence> |`
  and **Current stage** set to `solution`.

- [ ] **Step 1: Add the failing contracts:**

```bash
T=skills/tech-design/SKILL.md
step $T 1 > /tmp/t1.$$; step $T 2 > /tmp/t2.$$; step $T 3 > /tmp/t3.$$; step $T 4 > /tmp/t4.$$; step $T 5 > /tmp/t5.$$
# Load: the solution gate, the profile, and the simple track.
has /tmp/t1.$$ "Verdict: passed"
has /tmp/t1.$$ "placeholder"
has /tmp/t1.$$ "Stage 3 is skipped"
# An interrupted run continues from its draft.
has /tmp/t1.$$ "Verdict: draft"
has /tmp/t1.$$ "go to step 3"
# The no-tracked-changes rule is checked by comparing, not by demanding a clean tree.
has /tmp/t2.$$ "git status --porcelain"
has /tmp/t2.$$ "before"
lacks /tmp/t2.$$ "must be clean"
has /tmp/t2.$$ "never discards"
# Completeness loop: capped, and passes the draft by path.
has /tmp/t3.$$ "3 rounds"
has /tmp/t3.$$ "path to the draft"
has /tmp/t3.$$ "blocking"
# A conflict in any round goes back to Stage 2 without asking the user.
has /tmp/t4.$$ "in any round"
has /tmp/t4.$$ "conflict:"
has /tmp/t4.$$ "--remove-label stage:design --add-label stage:solution"
has /tmp/t4.$$ "Verdict: changes needed"
lacks /tmp/t4.$$ "factory:needs-you"
# Hand-off, including items that have no Stage 3 row.
has /tmp/t5.$$ "--remove-label stage:design --add-label stage:design-review"
has /tmp/t5.$$ "if it's missing"
# Stage 3 never escalates and never runs the risk check.
lacks $T "factory:risk-checker"
rm -f /tmp/t[1-5].$$
has skills/story/templates/item.md "| 3 | Tech design | design.md | pending |"
```

- [ ] **Step 2: Run** `scripts/test-contracts.sh`. Expected: `FAIL` lines for the skill and the item template.

- [ ] **Step 3: Write `SKILL.md`**, with the layout of `skills/solution/SKILL.md` (frontmatter, Inputs, Steps as `### N.`, Output, Quality checklist, Failure modes). The five steps are the spec's Procedure 1–5, with these decisions:
  - `description` triggers: "/factory:tech-design N", "design issue N", "continue issue N" after Stage 2.
  - **Step 1, Load:** the spec's four stops. On the simple track with Current stage `task-plan`, say "Stage 3 is skipped on the simple track" and stop, writing nothing. If `design.md` exists with `Verdict: draft`, read its `Rounds` value and go to step 3.
  - **Step 2, Design:** record `git status --porcelain` before the run; run `factory:engineer` in mode `design`; write its Design document into the template as the draft with `Verdict: draft` and `Rounds: 1/3`. The before/after comparison ignores `work/`. On a difference: stop, list the files, ask keep or discard; the skill never discards them itself.
  - **Step 3, Check completeness:** the spec's quality checklist. For "every change path exists", test each path with `test -e`. On gaps: mode `revise` with the path to the draft and the gap list, overwrite the draft, add 1 to `Rounds`. After round 3, move the remaining gaps into §14, marked **blocking** when they are a data change without an undo or a backup.
  - **Step 4, Conflict:** applies when the engineer returns the Conflict document in any round. The spec's four actions, with the Decisions log row from this task's Interfaces block. The stub `design.md` holds §1, the Conflict document's four sections, and §16.
  - **Step 5, Write and hand off:** the spec's step 5. Add the row `| 3 | Tech design | design.md | done |` to `item.md`'s Stages table if it's missing. If a label is missing, create it with `gh label create`, as the solution skill does.
  - Failure modes: writing function bodies; designing around a conflict; discarding the user's uncommitted work; asking the user anything other than keep/discard and redo; running the risk check here.

- [ ] **Step 4: Add the row** `| 3 | Tech design | design.md | pending |` to the Stages table in `plugins/factory/skills/story/templates/item.md`.

- [ ] **Step 5: Run** both scripts. Expected: `OK`, `PASS`.

- [ ] **Step 6: Commit** `feat(tech-design): add the tech-design skill`.

### Task 4: Stage 2 redoes a solution that Stage 3 sent back

**Files:**
- Modify: `plugins/factory/skills/solution/SKILL.md` (step 1, and a new branch before step 3)
- Modify: `docs/stages/02-solution.md` (procedure: the same rule, one paragraph)
- Test: `scripts/test-contracts.sh`

**Interfaces:**
- Consumes: Task 3's conflict row (`| <date> | design | conflict: … |`) and Current stage `solution`.

- [ ] **Step 1: Add the failing contracts**, next to the existing `step $S 1` lines:

```bash
# A solution sent back by Stage 3 is redone once; the second time goes to the user.
has /tmp/step1.$$ "conflict:"
has /tmp/step1.$$ "go to step 4"
has /tmp/step1.$$ "second"
has /tmp/step1.$$ "needs-you"
```

- [ ] **Step 2: Run** `scripts/test-contracts.sh`. Expected: four `FAIL` lines for `/tmp/step1.*`.

- [ ] **Step 3: Extend step 1 of the solution skill** with one bullet, "Sent back by Stage 3", applied when Current stage is `solution` and the last Decisions log row has Stage `design` and a Decision starting `conflict:`:
  - Count the `design` / `conflict:` rows in the log.
  - One row: set `solution.md`'s Gate to `Verdict: changes needed`, then go to step 4 with the conflict (from the row and from `design.md`) as extra input to the proposers and the architect. The risk check runs again in step 7 as usual.
  - A second row: don't redo. Escalate (step 8, needs-you) with the engineer's position (from `design.md`) and the architect's (from `solution.md` §5–6), and one question for the user.
  Don't renumber the steps: the existing contracts address them by number.

- [ ] **Step 4: Add the same rule** to `docs/stages/02-solution.md`, in its procedure, in two or three lines.

- [ ] **Step 5: Run** both scripts. Expected: `OK`, `PASS`.

- [ ] **Step 6: Commit** `feat(solution): redo a solution that tech design sent back`.

### Task 5: Release and clean up

**Files:**
- Modify: `plugins/factory/.claude-plugin/plugin.json` (`version`: `0.3.0`)
- Modify: `docs/pipeline.md` (Stage 3 row status; "Next")
- Modify: `README.md` (only if it lists the stages or commands)
- Delete: `docs/superpowers/plans/2026-12-10-stage-3-tech-design.md`

- [ ] **Step 1: Bump** `version` to `0.3.0`.
- [ ] **Step 2: Update `docs/pipeline.md`:** Stage 3 status becomes `✅ v0.3, awaiting a dry run`; remove item 1 from "Next" and renumber.
- [ ] **Step 3: Validate.** Run:

```bash
scripts/check-plugin.sh plugins/factory && scripts/test-contracts.sh && scripts/test-check-plugin.sh
claude plugin validate plugins/factory && claude plugin validate .
```

Expected: `OK`, `PASS`, the checker's own tests pass, and both validations succeed.

- [ ] **Step 4: Delete this plan** (`git rm`), per `CLAUDE.md` "Keep only what's current".
- [ ] **Step 5: Commit** `chore: release factory v0.3.0`.
