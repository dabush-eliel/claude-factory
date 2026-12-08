#!/usr/bin/env bash
# Checks a plugin's agents and skills against .claude/rules/authoring-claude-assets.md.
# Usage: scripts/check-plugin.sh <plugin-dir>
# Prints one "FAIL <path>: <reason>" line per problem, then "OK" if there were none.
set -u
dir="${1:?usage: check-plugin.sh <plugin-dir>}"
dir="${dir%/}"
problems=0

report() { echo "FAIL $1: $2"; problems=$((problems + 1)); }

# Prints the value of a frontmatter field (between the first two '---' lines).
field() {
  awk -v key="$2" '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---" { exit }
    NR > 1 && index($0, key ":") == 1 { sub("^" key ":[ ]*", ""); print; exit }
  ' "$1"
}

has_tool() { tr ',' '\n' <<<"$1" | sed 's/^ *//; s/ *$//' | grep -qx "$2"; }

# Checks that every relative markdown link in a file resolves.
check_links() {
  local file="$1" rel="$2" base target
  base="$(dirname "$file")"
  grep -oE '\]\([^)#][^)]*\)' "$file" | sed 's/^](//; s/)$//' | while read -r target; do
    case "$target" in http://*|https://*|mailto:*) continue ;; esac
    [ -e "$base/${target%%#*}" ] || echo "FAIL $rel: broken link $target"
  done
}

for f in "$dir"/agents/*.md; do
  [ -e "$f" ] || continue
  rel="agents/$(basename "$f")"
  base="$(basename "$f" .md)"
  name="$(field "$f" name)"
  [ "$name" = "$base" ] || report "$rel" "name '$name' does not match file"
  [ -n "$(field "$f" description)" ] || report "$rel" "missing description"
  tools="$(field "$f" tools)"
  denied="$(field "$f" disallowedTools)"
  if [ -z "$tools" ] && [ -z "$denied" ]; then
    report "$rel" "missing tools or disallowedTools"
  elif [ "$base" != "implementer" ]; then
    if [ -n "$tools" ]; then
      for t in Write Edit; do has_tool "$tools" "$t" && report "$rel" "writes files ($t)"; done
    else
      for t in Write Edit; do has_tool "$denied" "$t" || report "$rel" "writes files ($t not in disallowedTools)"; done
    fi
  fi
  links="$(check_links "$f" "$rel")"
  [ -z "$links" ] || { echo "$links"; problems=$((problems + 1)); }
done

for f in "$dir"/skills/*/SKILL.md; do
  [ -e "$f" ] || continue
  skill="$(basename "$(dirname "$f")")"
  rel="skills/$skill/SKILL.md"
  name="$(field "$f" name)"
  [ "$name" = "$skill" ] || report "$rel" "name '$name' does not match directory"
  [ -n "$(field "$f" description)" ] || report "$rel" "missing description"
  links="$(check_links "$f" "$rel")"
  [ -z "$links" ] || { echo "$links"; problems=$((problems + 1)); }
done

[ "$problems" -eq 0 ] && { echo OK; exit 0; }
exit 1
