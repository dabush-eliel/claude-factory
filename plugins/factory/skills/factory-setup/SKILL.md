---
name: factory-setup
description: Installs or updates the factory's baseline in the current repo — standing rules in .claude/rules, GitHub issue templates, factory labels and the work/ folder. Use when adopting the factory in a new repo, after upgrading the factory plugin, or when the user asks to "set up the factory" or "sync factory rules".
---
# Factory setup

Plugins can't ship rules, so this skill copies the factory's baseline into the consuming repo. The repo then owns its copies and may customise them.

## Steps
1. **Check the repo:** it must be a git repo; detect a GitHub remote (`gh repo view --json nameWithOwner`). If `gh` isn't authenticated, skip the label step and say so.
2. **Rules:** for each file in [templates/rules/](templates/rules/), copy it to `.claude/rules/<file>`.
   - If the file doesn't exist there, copy it.
   - If it exists and is identical, skip it.
   - If it exists and differs, show the diff and ask: keep local, take factory version, or merge. Never overwrite silently.
3. **Issue templates:** copy [templates/github/](templates/github/) into `.github/ISSUE_TEMPLATE/`, using the same conflict rule.
4. **Work folder:** create `work/README.md` (one line: "Factory work items, one folder per GitHub issue: `work/<issue>-<slug>/`") if missing.
5. **Labels** (idempotent; `--force` updates the colour and description):
   ```bash
   gh label create "type:feature" --color 1D76DB --description "New capability" --force
   gh label create "type:update"  --color 5319E7 --description "Change to existing behaviour" --force
   gh label create "type:fix"     --color FBCA04 --description "Known problem, known remedy" --force
   gh label create "type:bug"     --color D73A4A --description "Observed misbehaviour" --force
   gh label create "track:simple" --color C2E0C6 --description "Factory simple track" --force
   gh label create "track:full"   --color 0E8A16 --description "Factory full track" --force
   for s in story spec ux-review design design-review build review deploy done; do
     gh label create "stage:$s" --color EDEDED --description "Factory stage" --force
   done
   ```
6. **Report:** list what was added, skipped and left for the user to decide. Remind the user to commit the changes.
