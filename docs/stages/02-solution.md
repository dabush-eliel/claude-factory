# Stage 2 — Solution

**Goal:** turn the approved story into one agreed solution: what the user will experience, how it fits the current system, what it costs end to end, and which trade-offs were made.

**Input:** `story.md`, `triage.md`, `.claude/factory/profile.md`, the code, and (read-only) production data from the profile's sources.
**Output:** `work/<issue>-<slug>/solution.md`.
**Gate:** agents pass it, unless the risk check finds something that needs the user (see `../pipeline.md`).

The story says *what* and *why* from the user's side. The solution says *how*, at the product and system level. File-by-file detail belongs to Stage 3.

## Roles
| Agent | Responsible for | Uses |
|---|---|---|
| `product-manager` | Proposed solution; scope in and out; how each acceptance criterion is met; priority and impact | Story, profile priorities, usage analytics |
| `designer` (UI flag only) | User flows, screens, states (empty, loading, error), copy | Story, existing UI in the code |
| `architect` | Fit with the current system; constraints; options and trade-offs; rough estimate; risks | Code, profile constraints, data volumes, error rates |

## Procedure (full track)
1. **Propose.** `product-manager` drafts the solution. If the UI flag is set, `designer` drafts the UX at the same time from the same story. The skill merges both drafts.
2. **Assess.** `architect` reviews the proposal against the code and the profile and returns:
   - **Fit**: which parts of the system it lands in (cites real paths), and what already exists to reuse.
   - **Options**: when there is a real choice, 2–3 approaches with trade-offs, and a recommendation.
   - **Estimate**: rough size for each part of the work (design, implementation, tests, integration, monitoring and rollout) and the total.
   - **Concerns**: each marked *blocking* or *note*.
3. **Agree.** If there are blocking concerns, the PM and designer revise and the architect reassesses. Max 3 rounds; then escalate to the user with both positions.
4. **Risk check**, as in the pipeline doc. It covers user-visible changes, data the solution touches, and compatibility with existing users.
5. **Gate.** The skill writes `solution.md` and passes it, or posts the needs-you comment and waits.

**Sent back by Stage 3.** If the engineer finds the solution can't be built as agreed, Stage 3 records a `conflict:` row in the Decisions log and sets the item back to `solution`. Stage 2 then redoes the solution from step 1 with the conflict as extra input, and runs the risk check again. This happens once per item: if Stage 3 sends the same item back a second time, Stage 2 escalates to the user with the engineer's and the architect's positions.

## Light version (simple track)
`product-manager` and `architect` in one pass, with `designer` only if the UI flag is set. One option, a one-line estimate, then the risk check.

## `solution.md` sections
1. Summary: the solution in 3–5 lines.
2. User experience: flows, screens, states and copy (if UI).
3. Acceptance criteria → how each is met.
4. Scope: in and out.
5. System fit: where it lands; what is reused.
6. Options and trade-offs: the chosen one and why.
7. Estimate: per part, plus total.
8. Risks and concerns: open notes for Stage 3.
9. Data used: which production numbers informed the decision, with the queries behind them.
10. Gate: risk check result, verdict, and who passed it (agents or the user).

## Quality checklist
- [ ] Every acceptance criterion has a "how it's met".
- [ ] System fit cites files that exist.
- [ ] No blocking concern is left open.
- [ ] Every number in the estimate and the data section has a source.
- [ ] Nothing here is file-level design; that belongs to Stage 3.

## Decisions
| Decision | Choice | Why |
|---|---|---|
| Estimate units | S/M/L per part, plus a separate line for the user's own time (reviews, decisions) | Agents build at a different speed than people, so days mislead. |
