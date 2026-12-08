# Product profile

> Every factory agent reads this file before it decides anything. Agents only **read** production: they never write to a production database, change data, or modify any production service.

## Product stage
<!-- One of: prototype | beta | live. Agents use it to judge how careful a change must be. -->
- **prototype**: no one relies on it yet. Breaking changes and data resets are fine.
- **beta**: some real users. Breaking changes need a migration path; user data must survive.
- **live**: users depend on it. Anything that changes their experience or their data is weighed carefully.

**Stage:** <prototype | beta | live>

## Environments
<!-- Which environments exist (local, preview, staging, production) and where each one runs. -->
- …

## Production users
<!-- Whether real users exist right now, and how an agent can check (an analytics query, a DB count). Agents treat "unknown" as risky. -->
**Present:** <yes | no | unknown>
**How to check:** …

## Data sources (read-only)
<!-- Where agents look for facts: databases, analytics (PostHog), errors (Sentry), logs. Use read-only credentials only. Write "none" if there are none. -->
| Source | What it holds | How agents access it |
|---|---|---|
| none | — | — |

## Constraints
<!-- The architect weighs every solution against these. -->
- **Budget:** …
- **Deadlines:** …
- **Capacity:** …
- **Priorities:** …

## Standing rules
<!-- Added by the factory when you answer an escalation with "always". One line each: - <rule> — <date>, from #<issue> -->
