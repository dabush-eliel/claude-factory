# claude-factory

A Claude Code plugin marketplace. Its `factory` plugin takes work from a GitHub issue to deployed code through staged agents and skills, with a gate at every stage.

## Install in a repo
```bash
claude plugin marketplace add <owner>/claude-factory
claude plugin install factory@claude-factory
```
Then, inside the repo: `/factory:factory-setup` (rules, issue templates, labels, `work/`).

## Use
`/factory:story <issue-number>` starts a work item. See [docs/pipeline.md](docs/pipeline.md).

## Develop locally
```bash
claude --plugin-dir /path/to/claude-factory/plugins/factory
```
