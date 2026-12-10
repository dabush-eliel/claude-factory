# Design — <Title> (#<issue>)

**Rounds:** <n>/3
**Solution:** [solution.md](solution.md)    **Story:** [story.md](story.md)

<!-- Every section is filled in or marked "N/A — <why>". Empty is never allowed. -->

## 1. Summary
<the design in 3–5 lines>

## 2. Changes by file
| Path | new / change / delete | What changes |
|---|---|---|

## 3. Interfaces
<!-- exact signatures of new or changed public functions and types; API endpoints with request, response and error shapes; events. Code blocks for signatures and shapes only, no bodies. -->

## 4. Data
<!-- schema changes (DDL or ORM model); migrations: forward SQL, how it's undone, reversible?, rows affected (with source), run-time estimate (marked as an estimate); backfills; the backup taken before the migration and how to restore it -->

## 5. Tests
| # | Criterion | Test | Level | Key assertions |
|---|---|---|---|---|

**Fixtures:** …

## 6. Compatibility
<!-- what existing callers, clients, stored data and URLs keep working; deprecations -->

## 7. Security
<!-- authentication and permissions, input validation, secrets, personal data -->

## 8. Monitoring
<!-- logs, metrics, Sentry errors, PostHog events, alerts; how we'll know in production that it works -->

## 9. Rollout and rollback
<!-- flags, deploy order, the steps to undo, a kill switch -->

## 10. Infra and environments
<!-- config and env vars per environment, infrastructure changes -->

## 11. Seed and dev data
<!-- what local, preview and test environments need to show the feature -->

## 12. UX and DX
<!-- where each screen state from the solution lives; scripts, docs and tooling developers need -->

## 13. Decisions
| Decision | Alternatives | Why |
|---|---|---|

| Stage 2 note | How it's handled |
|---|---|

## 14. Open questions
<!-- for the Stage 4 reviewers; mark product-level ones, and mark a gap "blocking" when it is a data change without an undo or a backup -->
| # | Question | For (reviewers / product) | blocking? |
|---|---|---|---|

## 15. Verified
| Command | Result |
|---|---|

**Unverified:** <claims that couldn't be checked, or "none">

## 16. Gate
- [ ] Every section is filled in or `N/A — <why>`
- [ ] Every acceptance criterion has at least one named test
- [ ] Every "change" path exists; every "new" path fits the repo's layout
- [ ] Every new or changed public interface has an exact signature or shape
- [ ] A data change has forward SQL, an undo, a backup, and row counts with a source (or "no production data available")
- [ ] Every Stage 2 note is addressed in Decisions
- [ ] No function bodies, except an algorithm the signature and tests don't determine
- **Verdict:** draft | passed | changes needed
- **Passed by:** agents (completeness)
