#!/usr/bin/env bash
set -euo pipefail
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
isolated="$(mktemp -d)/brain"
mkdir -p "$isolated/hooks" && cp "$BRAIN/hooks/budget-check.sh" "$isolated/hooks/"
HOOK="$isolated/hooks/budget-check.sh"
fail() { echo "FAIL: $1" >&2; exit 1; }
tmp="$(mktemp -d)"

seq 160 > "$tmp/ok.md"
[ -z "$("$HOOK" "$tmp/ok.md" "$tmp/none")" ] || fail "160 lines should be silent"

seq 161 > "$tmp/big.md"
"$HOOK" "$tmp/big.md" "$tmp/none" | grep -q "161 lines" || fail "161 lines should warn"

[ -z "$("$HOOK" "$tmp/missing.md" "$tmp/none")" ] || fail "missing file should be silent"

printf '%s\n' $(seq 160) > "$tmp/no-newline.md"; printf '161' >> "$tmp/no-newline.md"
"$HOOK" "$tmp/no-newline.md" "$tmp/none" | grep -q "161 lines" || fail "last line without newline should count"

brain="$(mktemp -d)/brain"
mkdir -p "$brain/hooks" && cp "$HOOK" "$brain/hooks/"
printf '# Inbox\n\n<!-- items below -->\n' > "$brain/inbox.md"
for i in $(seq 9); do echo "- item $i" >> "$brain/inbox.md"; done
[ -z "$("$brain/hooks/budget-check.sh" "$tmp/ok.md" "$tmp/none")" ] || fail "9 inbox items should be silent"
echo "- item 10" >> "$brain/inbox.md"
"$brain/hooks/budget-check.sh" "$tmp/ok.md" "$tmp/none" | grep -q "10 items" || fail "10 inbox items should prompt /gh44-learn"

# Rules count toward the always-loaded budget
core="$(mktemp -d)"
seq 100 > "$core/CLAUDE.md"
mkdir -p "$core/rules"
seq 50 > "$core/rules/a.md"
[ -z "$("$HOOK" "$core/CLAUDE.md" "$core/rules")" ] || fail "150 lines in total should be silent"
seq 11 > "$core/rules/b.md"
"$HOOK" "$core/CLAUDE.md" "$core/rules" | grep -q "161 lines" || fail "CLAUDE.md plus rules over 160 should warn"

# Rules scoped to paths load on demand, so they do not count; other frontmatter does
{ printf -- '---\npaths:\n  - "**/*.ts"\n---\n'; seq 100; } > "$core/rules/b.md"
[ -z "$("$HOOK" "$core/CLAUDE.md" "$core/rules")" ] || fail "path-scoped rules should not count"
{ printf -- '---\nname: b\n---\npaths: text\n'; seq 100; } > "$core/rules/b.md"
"$HOOK" "$core/CLAUDE.md" "$core/rules" | grep -q "254 lines" || fail "a rule without paths frontmatter should count"

echo "PASS budget-check"
