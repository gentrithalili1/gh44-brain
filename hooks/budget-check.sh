#!/usr/bin/env bash
# SessionStart hook: tells Claude when the always-loaded core (CLAUDE.md plus rules)
# grew past its budget, or when the inbox holds enough captured items to sort.
file="${1:-$HOME/.claude/CLAUDE.md}"
rules="${2:-$HOME/.claude/rules/gh44}"
inbox="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/inbox.md"
limit=160
inbox_limit=10

core=()
[ -f "$file" ] && core+=("$file")
for rule in "$rules"/*.md; do
  [ -f "$rule" ] || continue
  # A rule scoped with `paths:` frontmatter loads only next to matching files.
  awk 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } /^paths:/ { scoped = 1; exit } END { exit !scoped }' "$rule" && continue
  core+=("$rule")
done
if [ "${#core[@]}" -gt 0 ]; then
  lines="$(awk 'END { print NR }' "${core[@]}")"
  if [ "$lines" -gt "$limit" ]; then
    echo "gh44: the rules loaded in every session (CLAUDE.md plus the unscoped files in rules/) are $lines lines, over the $limit-line budget; each line costs tokens on every turn. Suggest /gh44-learn review to the user: it moves what lint can check into lint rules and trims the rest."
  fi
fi

if [ -f "$inbox" ]; then
  items="$(awk '/<!-- items below -->/ { below = 1; next } below && /^- / { count++ } END { print count + 0 }' "$inbox")"
  if [ "$items" -ge "$inbox_limit" ]; then
    echo "gh44: inbox has $items items. Suggest /gh44-learn review to the user."
  fi
fi
exit 0
