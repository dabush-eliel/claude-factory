---
paths:
  - "**/*.ts"
  - "**/*.tsx"
---
# TypeScript rules
- Strict mode always; extend `@tutorials/tsconfig/base.json`. Never weaken compiler flags per package without a comment explaining why.
- No `any`. Use `unknown` and narrow. No non-null assertions (`!`) except in tests.
- Validate all external input (HTTP, env, files, LLM output) at the boundary with a schema (zod), then trust the types inside.
- Prefer small pure functions; keep I/O at the edges.
- Errors: throw `Error` subclasses with a clear message; never swallow errors silently.
- Named exports only. One concept per file.
- Demo code is read by learners: optimise for clarity over cleverness, and name things for what they mean.
