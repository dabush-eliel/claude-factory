---
name: story
description: Stage 1 of the factory. Turns a GitHub issue (feature, update, fix or bug) into a testable user story and triages it into the simple or full track. Use when the user says "start issue #N", "pick up issue N", "/factory:story N", or wants to begin any new piece of work from a GitHub issue.
---
# Stage 1 — Story & triage

Turn a GitHub issue into `story.md`, get a track decision from `factory:triage-analyst`, and pass the gate with the user's approval.

## Inputs
- An issue number (ask for one if not given). The current repo must be a git repo with a GitHub remote, and `gh` must be authenticated.

## Steps

### 1. Load the issue
```bash
gh issue view <N> --json number,title,body,labels,comments,author,url
```
If an issue is closed, or a `work/<N>-*` folder already exists, stop and ask whether to resume or restart.

### 2. Classify the type
Choose one of `feature`, `update`, `fix`, `bug` (definitions are in the table below). Use the issue's `type:*` label if it has one; otherwise infer from the text and state your inference.

| Type | Meaning | Required fields |
|---|---|---|
| feature | new capability | who, problem/goal, desired behaviour, acceptance criteria, out of scope |
| update | change existing behaviour | current behaviour, desired behaviour, who is affected, acceptance criteria |
| fix | known problem, known remedy | what is wrong, desired state, why now |
| bug | observed misbehaviour | steps to reproduce, expected, actual, environment, impact |

### 3. Sufficiency check
Rate each required field for the type as **present**, **inferable** or **missing**, using the issue body *and* comments. Rate a field inferable only if a reasonable reader would reach the same answer; anything that is a product decision counts as missing.
- **Nothing missing** → go to step 4.
- **Something missing** → ask the user only about missing fields. Send one batch of at most 5 questions, concrete and answerable, offering options where you can. Don't ask about inferable fields; they become listed assumptions.

For a bug, first look for the code path in the repo (Grep/Read). Reproduction steps you can derive from the code count as inferable.

### 4. Draft the story
Create `work/<N>-<slug>/` (slug: 3–5 kebab-case words from the title) and write:
- `story.md` from [templates/story.md](templates/story.md)
- `item.md` from [templates/item.md](templates/item.md)

Acceptance criteria rules:
- Given/When/Then, each one independently testable.
- Cover the happy path, at least one edge case, and at least one failure/invalid-input case.
- For a bug: one criterion reproduces the bug (it will become the failing test) and one guards against regression.
- No implementation details. The story says *what*, never *how*.

### 5. Triage
Run the `factory:triage-analyst` agent with the path to `story.md`. Write its report to `work/<N>-<slug>/triage.md` and copy the track and the `Designer in Stage 2` flag into `item.md`.

### 6. Gate
Run `factory:risk-checker` with the path to `story.md`, stage `story` and issue `<N>`. Keep its report as `work/<N>-<slug>/risk-story.md`.

**The gate passes without the user** when all of these hold:
- **Open questions** is empty (or each one is explicitly deferred to Stage 2);
- no assumption is a product decision (inferable facts are fine; choices about what to build are not);
- the risk check returns `pass`.

Then set `story.md`'s Gate section to `Verdict: passed`, `Passed by: agents`, and add a row to `item.md`'s Decisions log, and show the user a three-line summary: the story, the track and why.

**Otherwise ask the user** (they started this stage, so they're in the session). Show briefly:
- the story (persona/problem, criteria),
- the product-decision **assumptions** and open questions to settle,
- the risk checker's needs-you items, if any,
- the **track**, with its score and the 2–3 strongest pieces of evidence.

The user may edit criteria, override the track, or send it back. Record the outcome in `story.md`'s Gate section, with `Passed by: <user>`, and in `item.md`'s Decisions log. If they override the track, record their reason.

### 7. Sync to the issue (after the gate passes)
In `item.md`, set **Current stage** to `solution` and Stage 1's status to `done`.
```bash
gh issue edit <N> --add-label "type:<type>,track:<track>,stage:solution"
gh issue comment <N> --body-file <summary>
```
Write the summary to a temp file first: story one-liner, acceptance criteria, track and why, and the path to `work/`. Create any missing labels with `gh label create` (or tell the user to run `/factory:factory-setup`).

## Quality checklist (check before the gate)
- [ ] Every required field for the type is present or listed as an assumption
- [ ] Every acceptance criterion is testable and implementation-free
- [ ] Edge and failure cases are covered
- [ ] Out-of-scope is explicit (feature/update)
- [ ] Triage evidence names real files that exist in the repo

## Failure modes to avoid
- Asking questions the issue already answers.
- Silently inventing product decisions. Either ask, or list it as an assumption.
- Designing the solution here. Stop at *what* and *why*; *how* is Stage 2.
- Passing a story that rests on an unconfirmed product decision.
