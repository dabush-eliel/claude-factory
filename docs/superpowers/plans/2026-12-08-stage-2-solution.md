# Stage 2 (Solution) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship factory plugin v0.2.0. It adds Stage 2 (solution) with its three role agents, the product profile, the fact-based risk check and escalation flow that every gate uses, and it brings Stage 1 and setup in line with the v0.2 pipeline.

**Architecture:** The plugin is made of markdown assets: skills (procedures run in the user's session) and agents (roles with their own context). The `solution` skill runs `product-manager`, `designer` and `architect`, then `risk-checker`, and either passes the gate or posts a needs-you comment on the issue and stops. A bash checker script enforces the authoring rules on every asset, so each task can start with a failing check.

**Tech Stack:** Claude Code plugin format (markdown with YAML frontmatter), bash, `gh` CLI, `claude plugin validate`.

**Spec:** `docs/pipeline.md` (v0.2 design) and `docs/stages/02-solution.md`. Authoring rules: `.claude/rules/authoring-claude-assets.md`.

## Global Constraints
- Each agent's frontmatter has `name` (equal to its file name), `description` (with concrete triggers) and either `tools` or `disallowedTools`. `model` appears only with a reason.
- No agent except a future `implementer` may write files: `Write` and `Edit` may not appear in `tools`, and an agent that inherits tools must set `disallowedTools: Write, Edit, NotebookEdit`.
- Agents never write to production. Data access is read-only, through the sources listed in the profile.
- Each skill's frontmatter has `name` (equal to its directory name) and `description`. Its body has purpose, inputs, steps, output, quality checklist and failure modes.
- Every stage artifact ends with a **Gate** section: checklist, verdict, and who passed it (`agents` or the user's name).
- Profile path: `.claude/factory/profile.md`. Agent loops cap at 3 rounds. Estimates are S/M/L per part, plus a separate line for the user's own time.
- Escalation label: `factory:needs-you`. Stage labels (v0.2): `story solution design design-review task-plan build pr-review deploy done`.
- After `solution`, the next stage label is `stage:design` (full track) or `stage:task-plan` (simple track).
- Plugin version: `0.2.0`.

## Review Focus
1. **Missing profile.** Running `/factory:solution` in a repo with no `.claude/factory/profile.md` stops and points to `/factory:factory-setup`; it doesn't guess the product stage. Task 6, quality checklist and failure modes.
2. **Resuming after an escalation.** Running `/factory:solution <N>` again while `factory:needs-you` is on the issue reads the user's reply from the comments. It doesn't start over or post a second escalation. Task 6, step "Resume".
3. **A profile with no data sources** (no PostHog, no Sentry, no DB), which is the `tutorials` case. Agents say "no production data available" and don't invent numbers; the risk check treats it as "no production users" only if the profile says so. Tasks 3–5, output rules.
4. **Simple track with the UI flag set.** The light version still runs `designer`. Task 6, step "Propose".
5. **The architect still blocks after 3 rounds.** The skill escalates with both positions; it doesn't pass and doesn't loop forever. Task 6, step "Agree".

---

### Task 1: Asset checker

**Files:**
- Create: `scripts/check-plugin.sh`
- Create: `scripts/test-check-plugin.sh`
- Create: `tests/fixtures/bad-plugin/agents/bad-agent.md`
- Create: `tests/fixtures/bad-plugin/skills/broken/SKILL.md`

**Interfaces:**
- Produces: `scripts/check-plugin.sh <plugin-dir>` prints one `FAIL <relative-path>: <reason>` line per problem, then `OK` if none. Exit 0 if none, 1 otherwise. Later tasks run `scripts/check-plugin.sh plugins/factory` as their failing/passing check.

Checks:
1. `agents/*.md`: frontmatter `name` equals the file name without `.md`; `description` present; `tools` or `disallowedTools` present.
2. Agents: if `tools` is present, it contains neither `Write` nor `Edit`. If only `disallowedTools` is present, it contains both `Write` and `Edit`. Exempt: `implementer`.
3. `skills/*/SKILL.md`: `name` equals the directory name; `description` present.
4. Each relative markdown link in a SKILL.md or agent file (`](<path>)`, not `http`, not `#`) resolves to an existing file or directory relative to that file.

- [ ] **Step 1: Write the fixtures and the test**

`bad-agent.md`: frontmatter with `name: wrong-name`, no `description`, `tools: Read, Edit`.
`broken/SKILL.md`: `name: not-broken`, a description, and a body linking `[t](templates/missing.md)`.

`test-check-plugin.sh` asserts:
- Running on `tests/fixtures/bad-plugin` exits 1, and the output contains each of:
  - `FAIL agents/bad-agent.md: name 'wrong-name' does not match file`
  - `FAIL agents/bad-agent.md: missing description`
  - `FAIL agents/bad-agent.md: writes files (Edit)`
  - `FAIL skills/broken/SKILL.md: name 'not-broken' does not match directory`
  - `FAIL skills/broken/SKILL.md: broken link templates/missing.md`
- Running on `plugins/factory` exits 0 and prints `OK`.

It prints `PASS`, or `FAIL: <which assertion>` and exits 1.

- [ ] **Step 2: Run it and see it fail**

Run: `bash scripts/test-check-plugin.sh`
Expected: fails, because `check-plugin.sh` doesn't exist yet.

- [ ] **Step 3: Implement `scripts/check-plugin.sh`**

Plain bash and awk, no dependencies. Read frontmatter between the first two `---` lines. Works with macOS (BSD) tools.

- [ ] **Step 4: Run it and see it pass**

Run: `bash scripts/test-check-plugin.sh`
Expected: `PASS`. The v0.1 plugin already passes the checks.

- [ ] **Step 5: Commit**

```bash
git add scripts tests
git commit -m "chore: add plugin asset checker"
```

### Task 2: Product profile and setup for v0.2

**Files:**
- Create: `plugins/factory/skills/factory-setup/templates/profile.md`
- Modify: `plugins/factory/skills/factory-setup/SKILL.md`

**Interfaces:**
- Produces: profile headings that every agent reads, exactly:
  `## Product stage`, `## Environments`, `## Production users`, `## Data sources (read-only)`, `## Constraints`, `## Standing rules`.
  - `## Production users` holds one line, `**Present:** yes | no | unknown`, plus how to check.
  - `## Data sources (read-only)` is a table: `| Source | What it holds | How agents access it |`, with `none` rows allowed.
  - `## Constraints` has `Budget`, `Deadlines`, `Capacity` and `Priorities` lines.
  - `## Standing rules` is a list. Each entry is `- <rule> — <date>, from #<issue>`.

- [ ] **Step 1: Failing check**

Add a link `[templates/profile.md](templates/profile.md)` to `factory-setup/SKILL.md`, then run `scripts/check-plugin.sh plugins/factory`.
Expected: `FAIL skills/factory-setup/SKILL.md: broken link templates/profile.md`.

- [ ] **Step 2: Write `templates/profile.md`**

Use the headings above, each with one line of guidance in an HTML comment explaining what to write and why agents need it. The product stage values are `prototype | beta | live`, each with one line on what it means for risk. Add a top note: agents only read production; they never write to it.

- [ ] **Step 3: Update `factory-setup/SKILL.md`**
- New step after **Work folder**: **Profile.** If `.claude/factory/profile.md` doesn't exist, copy the template. Fill in what can be detected (deploy config, `.env.example` keys, connected MCP servers such as PostHog, Sentry or Supabase). Then ask the user, in one batch, for: product stage, production users, data sources and how to access them read-only, and constraints. If the profile exists, leave it as it is.
- Labels: replace the stage loop list with `story solution design design-review task-plan build pr-review deploy done`. Add:
  - `gh label create "factory:needs-you" --color B60205 --description "Factory is waiting for a human decision" --force`
  - `gh label create "source:signals" --color BFD4F2 --description "Filed from production signals" --force`
- Report step: mention the profile.

- [ ] **Step 4: Check passes**

Run: `scripts/check-plugin.sh plugins/factory`
Expected: `OK`.

- [ ] **Step 5: Commit**

```bash
git add plugins/factory/skills/factory-setup
git commit -m "feat(setup): product profile and v0.2 labels"
```

### Task 3: `risk-checker` agent

**Files:**
- Create: `plugins/factory/agents/risk-checker.md`

**Interfaces:**
- Consumes: the profile headings from Task 2.
- Produces: input is the artifact path, the stage name and the issue number. It returns exactly:

```markdown
# Risk check — <stage> — #<issue>

**Verdict:** pass | needs-you
**Basis:** <one line: product stage, production users yes/no/unknown, data sources used>

## Facts gathered
| Question | Answer | Source |
|---|---|---|

## Needs you            <!-- only when the verdict is needs-you -->
| # | Item | Why it needs you | Evidence | Question |
|---|---|---|---|---|
```

Evidence cells hold file paths with line ranges, short snippets, query text with its result, or links.

- [ ] **Step 1: Failing check**

Create the file with frontmatter only: `name: risk-checker` and `tools: Read, Edit`.
Run: `scripts/check-plugin.sh plugins/factory`
Expected: `FAIL agents/risk-checker.md: missing description` and `writes files (Edit)`.

- [ ] **Step 2: Write the agent**
- Frontmatter: a `description` that names its triggers (at every factory gate, before a stage passes). Use `disallowedTools: Write, Edit, NotebookEdit` rather than a `tools` list, so it inherits the session's MCP data tools (PostHog, Sentry, DB). Explain this choice in one line in the body.
- **Check this assumption first:** confirm in the Claude Code sub-agents docs that plugin agents honour `disallowedTools`. If they don't, use `tools: Read, Grep, Glob, Bash` for this agent and for Tasks 4–5, write in the body that MCP data sources aren't available to it, and tell the user. Tasks 4 and 5 rely on the outcome.
- Body: role, inputs, constraints (read-only, no writes to production, no SQL that modifies data, no `gh` writes), and the procedure from `docs/pipeline.md` "Gates":
  1. Read the profile.
  2. Gather facts: production users, data the change touches (row counts and shapes), migrations or data fixes, what current users would notice.
  3. Apply the pass rules: small, spelled out in the issue, straightforward, or the facts show nobody can be hurt.
  4. Check the profile's **Standing rules**; each one that applies is either satisfied or becomes a needs-you item.
- Unknowns: if production users are `unknown` and the change could affect users or data, that's needs-you. If the profile lists no data sources, say so in **Basis** and never invent numbers.
- Definition of done: every needs-you item has evidence and one concrete question.

- [ ] **Step 3: Check passes**

Run: `scripts/check-plugin.sh plugins/factory`
Expected: `OK`.

- [ ] **Step 4: Commit**

```bash
git add plugins/factory/agents/risk-checker.md
git commit -m "feat(agents): risk-checker for fact-based gates"
```

### Task 4: `product-manager` and `designer` agents

**Files:**
- Create: `plugins/factory/agents/product-manager.md`
- Create: `plugins/factory/agents/designer.md`

**Interfaces:**
- Consumes: `story.md`, `triage.md`, the profile. On a revision round it also gets the architect's concerns.
- Produces:
  - `product-manager` returns `# Proposal — #<issue>` with sections `## Summary`, `## Acceptance criteria → how met` (table `| # | Criterion | How it's met |`), `## Scope` (`**In:**` / `**Out:**`), `## Impact and priority` (with usage numbers and their source, or "no production data available"), and `## Changes from last round` (revision rounds only).
  - `designer` returns `# UX — #<issue>` with `## Flows`, `## Screens and states` (for each screen: empty, loading, error and success), `## Copy`, and `## Changes from last round` (revision rounds only).

- [ ] **Step 1: Failing check**

Create both files with frontmatter `name` only.
Run: `scripts/check-plugin.sh plugins/factory`
Expected: `missing description` FAIL lines for both.

- [ ] **Step 2: Write the agents**
- `product-manager`: `disallowedTools: Write, Edit, NotebookEdit` (it needs analytics MCP tools). It says *how* at the product level; no file-level design. It must cover every acceptance criterion and never change a criterion; if one can't be met, it says so under Scope.
- `designer`: `tools: Read, Grep, Glob` (no data access needed). It reuses existing UI patterns found in the code and names the files it looked at.
- Both: role, inputs, constraints, procedure, the exact output format above, and a definition of done.

- [ ] **Step 3: Check passes**

Run: `scripts/check-plugin.sh plugins/factory`
Expected: `OK`.

- [ ] **Step 4: Commit**

```bash
git add plugins/factory/agents/product-manager.md plugins/factory/agents/designer.md
git commit -m "feat(agents): product-manager and designer for stage 2"
```

### Task 5: `architect` agent

**Files:**
- Create: `plugins/factory/agents/architect.md`

**Interfaces:**
- Consumes: the proposal (and the UX, if any) from Task 4, `story.md`, `triage.md`, the profile. A mode: `full` or `light`.
- Produces: `# Assessment — #<issue>` with:
  - `## Fit`: where it lands (real paths) and what's reused.
  - `## Options`: 2–3 options with trade-offs and a recommendation, only when there's a real choice. In light mode, a single option.
  - `## Estimate`: table `| Part | Size (S/M/L) | Why |` with rows Design, Implementation, Tests, Integration, Monitoring & rollout, and Total. Then `**Your time:** S/M/L — <reviews/decisions expected>`. In light mode, one line.
  - `## Concerns`: table `| # | Concern | blocking / note | Evidence |`.
  - `## Data used`: numbers with the query or source behind each, or "no production data available".

- [ ] **Step 1: Failing check**

Create the file with frontmatter `name` only.
Run: `scripts/check-plugin.sh plugins/factory`
Expected: `FAIL agents/architect.md: missing description`.

- [ ] **Step 2: Write the agent**

`disallowedTools: Write, Edit, NotebookEdit`. It reads the profile's Constraints. It cites real paths and marks estimates "estimated" when the repo has no related code. A concern is *blocking* only if the proposal can't work as written, or breaks a constraint or a standing rule.

- [ ] **Step 3: Check passes**

Run: `scripts/check-plugin.sh plugins/factory`
Expected: `OK`.

- [ ] **Step 4: Commit**

```bash
git add plugins/factory/agents/architect.md
git commit -m "feat(agents): architect for stage 2"
```

### Task 6: `solution` skill and `solution.md` template

**Files:**
- Create: `plugins/factory/skills/solution/SKILL.md`
- Create: `plugins/factory/skills/solution/templates/solution.md`
- Create: `plugins/factory/skills/solution/templates/escalation.md`

**Interfaces:**
- Consumes: the outputs of Tasks 3–5, the profile headings, and `item.md` fields from Stage 1 (Track, UI/UX stage, Current stage, Decisions log).
- Produces: `work/<N>-<slug>/solution.md`. Its sections are those listed in `docs/stages/02-solution.md` ("`solution.md` sections" 1–10), and its Gate section has `**Risk check:** pass | needs-you`, `**Verdict:** passed | waiting | changes needed` and `**Passed by:** agents | <user>`. The `escalation.md` comment template opens with the marker `<!-- factory:needs-you stage=solution -->`, which the resume step looks for.

- [ ] **Step 1: Failing check**

Create SKILL.md with frontmatter `name: solution` and a description, and a body that links `templates/solution.md` and `templates/escalation.md`.
Run: `scripts/check-plugin.sh plugins/factory`
Expected: two `broken link` FAIL lines.

- [ ] **Step 2: Write the templates**
- `solution.md`: the 10 sections, with the Gate section as above.
- `escalation.md`: the marker, one line on what's waiting, the risk checker's **Needs you** table, and "Reply on this issue with a decision for each item. Say 'always' to make it a standing rule."

- [ ] **Step 3: Write SKILL.md**

Steps:
1. **Load.** Find `work/<N>-*`. Stop if it's missing, if the story gate hasn't passed, or if there's no profile (tell the user to run `/factory:factory-setup`).
2. **Resume.** If the issue has the `factory:needs-you` label, find the latest marker comment and the user's replies after it. Record each decision in `item.md`'s Decisions log. Append "always" answers to the profile's Standing rules. Remove the label. If the answers change the solution, continue at step 4 with them as input; otherwise go to step 8.
3. **Read** the track and UI flag from `item.md`.
4. **Propose.** Run `product-manager`. If the UI flag is yes, run `designer` in parallel. This applies on both tracks.
5. **Assess.** Run `architect` in `full` or `light` mode, according to the track.
6. **Agree.** If there are blocking concerns, run the proposers again with the concerns, then the architect again. Cap at 3 rounds in total. If concerns are still blocking, go to step 8 with an escalation of both positions, without calling the risk checker.
7. **Write** `solution.md` from the template, then run `risk-checker` with its path, the stage `solution` and `<N>`.
8. **Gate.**
   - On **pass**: fill in the Gate section, set `item.md` Current stage to `design` (full) or `task-plan` (simple), add a Decisions log row, then run `gh issue edit <N> --remove-label stage:solution --add-label stage:<next>` and post a summary comment (summary, chosen option, estimate total, path).
   - On **needs-you**: write the comment from `escalation.md` to a temp file, run `gh issue comment <N> --body-file <file>` and `gh issue edit <N> --add-label factory:needs-you`, set the Gate verdict to `waiting`, tell the user in one line, and stop.

Add the quality checklist from `docs/stages/02-solution.md`, plus failure modes: guessing a missing profile, re-escalating something already answered, editing acceptance criteria, putting file-level design here, and passing with an open blocking concern.

- [ ] **Step 4: Check passes**

Run: `scripts/check-plugin.sh plugins/factory && claude plugin validate plugins/factory`
Expected: `OK`, then `✔ Validation passed`. The validator lists the `factory:solution` skill.

- [ ] **Step 5: Commit**

```bash
git add plugins/factory/skills/solution
git commit -m "feat(solution): stage 2 skill and templates"
```

### Task 7: Bring Stage 1 in line with v0.2

**Files:**
- Modify: `plugins/factory/skills/story/SKILL.md` (step 5 Triage, step 6 Gate, step 7 Sync, failure modes)
- Modify: `plugins/factory/skills/story/templates/story.md` (Gate)
- Modify: `plugins/factory/skills/story/templates/item.md` (Stages table)
- Modify: `plugins/factory/agents/triage-analyst.md` (UI/UX stage wording)
- Modify: `docs/stages/01-story.md` (Decisions table, UI/UX line)

**Interfaces:**
- Produces: on pass, `item.md` Current stage becomes `solution` and the issue gets `stage:solution`. Stage 2 relies on both.

- [ ] **Step 1: Failing check**

Run: `grep -n "stage:spec\|gate is always the user" plugins/factory/skills/story/SKILL.md`
Expected: matches. They must be gone by Step 3.

- [ ] **Step 2: Edit**
- `story` step 6 Gate: the gate passes without the user when there are no open questions, no assumption is a product decision, and `risk-checker` (stage `story`) returns pass. Otherwise, ask the user in session (they started the stage, so they're present).
- Step 7: sync on pass, with `stage:solution`.
- Failure mode "Approving your own work…" becomes: "Passing a story that rests on an unconfirmed product decision."
- `story.md` Gate: `**Passed by:** agents | <user> on <date>`.
- `item.md` Stages table: add row `| 2 | Solution | solution.md | pending |`.
- `triage-analyst`: "UI/UX stage" becomes "Designer in Stage 2", in both the Rubric note and the output line.
- `01-story.md`: change the "Who approves" row to match, and the UI line to "the designer joins Stage 2 when…".

- [ ] **Step 3: Check passes**

Run: `grep -n "stage:spec\|gate is always the user" plugins/factory/skills/story/SKILL.md; scripts/check-plugin.sh plugins/factory`
Expected: no grep output, then `OK`.

- [ ] **Step 4: Commit**

```bash
git add plugins/factory docs/stages/01-story.md
git commit -m "feat(story): align stage 1 gate and labels with v0.2"
```

### Task 8: Release v0.2.0

**Files:**
- Modify: `plugins/factory/.claude-plugin/plugin.json` (`version`, `description`)
- Modify: `.claude-plugin/marketplace.json` (plugin `description`)
- Modify: `CLAUDE.md` (Layout: `scripts/check-plugin.sh`, `docs/superpowers/`; Working on the factory: run the checker before validating)
- Modify: `docs/pipeline.md` (add a `Status` column: 1 ✅ v0.2, 2 ✅ v0.2, the rest ⏳)

- [ ] **Step 1: Edit**
- `version` becomes `"0.2.0"`.
- Both descriptions become: `"Staged delivery pipeline: story, solution, tech design, design review, task plan, build, PR review, deploy — agents pass the gates and escalate risky changes to you."`

- [ ] **Step 2: Verify**

Run: `bash scripts/test-check-plugin.sh && claude plugin validate plugins/factory && claude plugin validate .`
Expected: `PASS`, then `✔ Validation passed` twice. The plugin validator lists the skills `factory-setup`, `solution` and `story`, and the agents `architect`, `designer`, `product-manager`, `risk-checker` and `triage-analyst`.

- [ ] **Step 3: Commit**

```bash
git add -A -- . ':!factory-handoff.md'
git commit -m "chore: release factory v0.2.0"
```
