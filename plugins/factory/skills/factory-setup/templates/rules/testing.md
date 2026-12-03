# Testing rules
- Every behaviour change ships with tests. A bug fix starts with a failing test that reproduces it.
- Vitest for unit/integration, Playwright for end-to-end UI.
- Test behaviour through public interfaces, not implementation details.
- No test may hit the network or a real paid API unless it is explicitly marked as an integration test and skipped by default.
- `pnpm check` must be green before a stage is marked done. Report failures honestly with output; never mark failing work as done.
