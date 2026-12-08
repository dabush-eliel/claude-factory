---
name: factory-setup
description: Installs or updates the factory's baseline in the current repo — standing rules in .claude/rules, GitHub issue templates, factory labels, the work/ folder and the product profile (.claude/factory/profile.md). Use when adopting the factory in a new repo, after upgrading the factory plugin, or when the user asks to "set up the factory" or "sync factory rules".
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
5. **Profile:** if `.claude/factory/profile.md` doesn't exist, create it from [templates/profile.md](templates/profile.md). If it exists, leave it as it is.
   - Fill in what you can detect: deploy config (e.g. `vercel.json`, `fly.toml`, CI workflows), `.env.example` keys, and connected MCP servers such as PostHog, Sentry or Supabase.
   - Then ask the user, in one batch, for what you couldn't detect: product stage, whether there are production users, the data sources and how agents may access them read-only, and the constraints.
   - Never record credentials in the profile; name where they live instead.
6. **Labels** (idempotent; `--force` updates the colour and description):
   ```bash
   gh label create "type:feature" --color 1D76DB --description "New capability" --force
   gh label create "type:update"  --color 5319E7 --description "Change to existing behaviour" --force
   gh label create "type:fix"     --color FBCA04 --description "Known problem, known remedy" --force
   gh label create "type:bug"     --color D73A4A --description "Observed misbehaviour" --force
   gh label create "track:simple" --color C2E0C6 --description "Factory simple track" --force
   gh label create "track:full"   --color 0E8A16 --description "Factory full track" --force
   for s in story solution design design-review task-plan build pr-review deploy done; do
     gh label create "stage:$s" --color EDEDED --description "Factory stage" --force
   done
   gh label create "factory:needs-you" --color B60205 --description "Factory is waiting for a human decision" --force
   gh label create "source:signals"    --color BFD4F2 --description "Filed from production signals" --force
   ```
7. **Report:** list what was added, skipped and left for the user to decide, including any profile fields still marked `…` or `unknown`. Remind the user to commit the changes.
