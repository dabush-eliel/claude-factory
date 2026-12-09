# claude-factory

A Claude Code plugin marketplace. Its main plugin, `factory`, is a software factory: agents, skills and hooks that take a work item from a GitHub issue to deployed code, with a gate at every stage. Consuming repos (e.g. `tutorials`) install the plugin; this repo is where the factory itself is designed and built.

## Layout
- `.claude-plugin/marketplace.json` — marketplace catalog
- `plugins/factory/` — the plugin
  - `.claude-plugin/plugin.json` — manifest (bump `version` on every release)
  - `skills/<name>/SKILL.md` — procedures; templates in `skills/<name>/templates/`
  - `agents/<name>.md` — roles (invoked as `factory:<name>`)
- `docs/pipeline.md` — the pipeline map and status of each stage
- `docs/stages/NN-<stage>.md` — design doc per stage (the *why*; skills/agents are the *how*)
- `docs/superpowers/` — implementation plans, only while they're being executed
- `scripts/check-plugin.sh` — checks every agent and skill against the authoring rules (`scripts/test-check-plugin.sh` tests the checker); `scripts/test-contracts.sh` pins behaviour the checker can't see

## Constraints of the plugin format
- Plugins cannot ship rules or CLAUDE.md. Standing rules for consuming repos are templates in `skills/factory-setup/templates/rules/`, installed into the repo by `/factory:factory-setup`.
- Plugin agents ignore `permissionMode`, `hooks` and `mcpServers` frontmatter.

## Working on the factory
- Stages are designed one at a time with the user: design doc first, then skill(s) and agent(s), then a dry run on a real issue.
- Check, then validate, before committing: `scripts/check-plugin.sh plugins/factory` and `scripts/test-contracts.sh`, then `claude plugin validate plugins/factory` and `claude plugin validate .`
- Try it locally: `claude --plugin-dir ./plugins/factory` from a consuming repo.
- Follow `.claude/rules/authoring-claude-assets.md` for every agent, skill and template.

## Keep only what's current
- Delete a file once it's no longer needed: executed plans, handoffs, superseded designs, scratch notes. Git history keeps them.
- When a decision changes, update the design doc in place rather than adding a new one next to it. An outdated plan or design must never sit beside the current one, where it can contradict the direction.
