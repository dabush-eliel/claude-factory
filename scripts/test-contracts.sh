#!/usr/bin/env bash
# Pins behaviour contracts in the factory's skills and agents that the asset checker can't see.
set -u
cd "$(dirname "$0")/../plugins/factory" || exit 1
fails=0
has()  { grep -qF -- "$2" "$1" || { echo "FAIL $1: missing: $2"; fails=$((fails+1)); }; }
lacks(){ ! grep -qF -- "$2" "$1" || { echo "FAIL $1: must not contain: $2"; fails=$((fails+1)); }; }
# Prints the text of one '### N.' step of a skill.
step() { awk -v n="### $2." 'index($0,n)==1{on=1;print;next} /^### /{on=0} /^## /{on=0} on' "$1"; }

S=skills/solution/SKILL.md
# Resume after a disagreement re-runs the risk check and closes the overridden concerns.
step $S 2 > /tmp/step2.$$
has /tmp/step2.$$ "go to step 7"
has /tmp/step2.$$ "overridden by"
# Resume is detected from the work item too, not only the label; the label goes only at the gate.
has /tmp/step2.$$ "Verdict: waiting"
lacks /tmp/step2.$$ "--remove-label factory:needs-you"
step $S 8 > /tmp/step8.$$
has /tmp/step8.$$ "--remove-label factory:needs-you"
# Placeholder profile values stop the skill.
step $S 1 > /tmp/step1.$$
has /tmp/step1.$$ "placeholder"
# The story gate is read from story.md, which has one.
has /tmp/step1.$$ "Verdict: passed"
lacks skills/story/SKILL.md "Gate sections of \`story.md\` and \`item.md\`"
rm -f /tmp/step[128].$$

R=agents/risk-checker.md
# Earlier decisions are inputs, not new escalations.
has $R "Decisions log"
# Placeholder users count as unknown.
has $R "placeholder"
# UI changes the issue asked for pass; only unrequested or breaking ones escalate.
lacks $R "a change to what current users see or do in a beta or live product"
has $R "that the issue didn't ask for"

E=agents/engineer.md
# Inherits data tools; can't write files; runs on the session's model.
has $E "disallowedTools: Write, Edit, NotebookEdit"
lacks $E "model:"
# Two outputs: a design, or a conflict with the solution.
has $E "# Design — #<issue>"
has $E "# Conflict — #<issue>"
# Claims it couldn't check are marked, and every command it ran is listed.
has $E "unverified"
has $E "## 15. Verified"
# Commands that are never run.
has $E "installs packages"
has $E "changes git state"

D=skills/tech-design/templates/design.md
# All 16 sections, in the spec's order.
for h in "## 1. Summary" "## 2. Changes by file" "## 3. Interfaces" "## 4. Data" "## 5. Tests" "## 6. Compatibility" "## 7. Security" "## 8. Monitoring" "## 9. Rollout and rollback" "## 10. Infra and environments" "## 11. Seed and dev data" "## 12. UX and DX" "## 13. Decisions" "## 14. Open questions" "## 15. Verified" "## 16. Gate"; do has $D "$h"; done
has $D "**Verdict:** draft | passed | changes needed"
has $D "**Passed by:** agents (completeness)"
# The risk check belongs to Stage 4.
lacks $D "Risk check"

[ "$fails" -eq 0 ] && echo PASS || exit 1
