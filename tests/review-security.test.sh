#!/usr/bin/env bash
# Security runs with --security, or by itself only on the narrow triggers.
set -euo pipefail
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { echo "FAIL: $1" >&2; exit 1; }
review="$BRAIN/skills/ship/gh44-code-review/SKILL.md"
implement="$BRAIN/skills/build/gh44-implement/SKILL.md"
agent="$BRAIN/agents/gh44-security-reviewer.md"
triggers="login, sessions, permissions, passwords, secrets, tokens, payments or uploads work."

for skill in "$review" "$implement"; do
  grep '^argument-hint:' "$skill" | grep -q -- '--security' || fail "$skill does not take --security"
done
grep 'code-review/SKILL.md' "$implement" | grep -q -- '--security' || fail "gh44-implement does not pass --security to its review"
grep 'gh44-security-reviewer' "$review" | grep -q -- '--security' || fail "the dispatch step ignores --security"
grep '^description:' "$agent" | grep -q -- '--security' || fail "the security reviewer's description does not name --security"
for file in "$review" "$agent"; do
  grep -qF "the diff changes how $triggers" "$file" || fail "$file does not have the narrow triggers"
done
! grep -qi 'in doubt, run it' "$review" || fail "SKILL.md still runs security in doubt"

echo "PASS review-security"
