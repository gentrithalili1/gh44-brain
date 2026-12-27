#!/usr/bin/env bash
# The everyday review opens no browser: UX and UI are reached only through --ui.
set -euo pipefail
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { echo "FAIL: $1" >&2; exit 1; }
review="$BRAIN/skills/ship/gh44-code-review"

for text in UX.md UI.md gh44-ux-reviewer gh44-ui-reviewer; do
  ! grep -q -- "$text" "$review/SKILL.md" || fail "SKILL.md names $text, which only BROWSER.md may do"
done
while IFS= read -r line; do
  [[ "$line" == *--ui* ]] || fail "SKILL.md points to BROWSER.md without --ui: $line"
done < <(grep "BROWSER.md" "$review/SKILL.md")
for reviewer in ux ui; do
  grep '^description:' "$BRAIN/agents/gh44-$reviewer-reviewer.md" | grep -q -- '--ui' || fail "$reviewer reviewer can start without --ui"
  grep -q "gh44-$reviewer-reviewer" "$review/BROWSER.md" || fail "BROWSER.md does not dispatch the $reviewer reviewer"
done
for skill in build/gh44-implement ship/gh44-code-review; do
  grep '^argument-hint:' "$BRAIN/skills/$skill/SKILL.md" | grep -q -- '--ui' || fail "$skill does not take --ui"
done

echo "PASS review-ui"
