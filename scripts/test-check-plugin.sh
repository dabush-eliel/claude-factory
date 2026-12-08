#!/usr/bin/env bash
# Tests scripts/check-plugin.sh against a broken fixture and the real plugin.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
check="$root/scripts/check-plugin.sh"
fail() { echo "FAIL: $1"; exit 1; }

out="$(bash "$check" "$root/tests/fixtures/bad-plugin" 2>&1)"; code=$?
[ "$code" -eq 1 ] || fail "bad-plugin should exit 1, got $code"
for want in \
  "FAIL agents/bad-agent.md: name 'wrong-name' does not match file" \
  "FAIL agents/bad-agent.md: missing description" \
  "FAIL agents/bad-agent.md: writes files (Edit)" \
  "FAIL skills/broken/SKILL.md: name 'not-broken' does not match directory" \
  "FAIL skills/broken/SKILL.md: broken link templates/missing.md"; do
  grep -qF -- "$want" <<<"$out" || fail "missing line: $want"
done

out="$(bash "$check" "$root/plugins/factory" 2>&1)"; code=$?
[ "$code" -eq 0 ] || fail "plugins/factory should exit 0, got $code: $out"
[ "$(tail -1 <<<"$out")" = "OK" ] || fail "plugins/factory should print OK"

echo PASS
