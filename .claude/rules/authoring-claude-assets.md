---
paths:
  - "plugins/**"
  - "docs/**"
  - "CLAUDE.md"
---
# Authoring agents, skills and rules

The quality bar for the factory's own building blocks.

## Which asset to use
- **Rule template** (`skills/factory-setup/templates/rules/*.md`): a standing constraint for a consuming repo ("no `any`"). Short, imperative, no procedures. Scope with `paths:` frontmatter when it only matters for some files.
- **Skill** (`skills/<name>/SKILL.md`): a repeatable *procedure* with steps, templates and checklists. Runs in the main conversation, so it is the right place for anything that talks with the user.
- **Agent** (`agents/<name>.md`): a *role* with its own context window and least-privilege tools. Use one for isolation, an independent opinion, or heavy reading that would flood the main context. Agents cannot ask the user questions: they return findings, and the calling skill talks to the user.
- **Hook**: only for things that must *always* happen with no judgment involved (formatting, blocking a forbidden command).

## Every agent
- Frontmatter: `name`, `description` (says *when* to use it, with concrete triggers), `tools` (least privilege; reviewers and analysts get no Write/Edit), `model` only with a reason.
- Body: role, inputs it expects, procedure, exact output format, definition of done.
- One responsibility. If the description needs "and", split it.

## Every skill
- Frontmatter: `name`, `description` (what and when, written so it triggers correctly).
- Body: purpose, inputs, steps, output, quality checklist, failure modes.
- Long templates go in `templates/` next to SKILL.md and are referenced by relative path.

## Every stage artifact
- Lives in the consuming repo's `work/<issue>-<slug>/`, follows its stage template, and ends with a **Gate** section: checklist, verdict (pass / changes needed), and who approved.
