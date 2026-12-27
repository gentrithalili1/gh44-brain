#!/usr/bin/env bash
# Checks that an installed gh44-brain works. Changes nothing. Exits 1 when something is broken.
# Run by install.sh at the end, and alone with `install.sh --check`.
set -uo pipefail
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$BRAIN/lib/setup.sh"

if [ -t 1 ]; then
  green=$'\033[32m' red=$'\033[31m' yellow=$'\033[33m' reset=$'\033[0m'
else
  green="" red="" yellow="" reset=""
fi
problems=0
# result NAME PROBLEMS FIX: one line per check; PROBLEMS is empty when it passed.
result() {
  if [ -z "$2" ]; then
    printf '      %s✓%s %s\n' "$green" "$reset" "$1"
  else
    printf '      %s✗%s %s:%s. %s\n' "$red" "$reset" "$1" "$2" "$3"
    problems=$((problems + 1))
  fi
}

if ! type -P jq > /dev/null; then
  result jq " missing" "Run install.sh"
  exit 1
fi
off=" $(list_off | tr '\n' ' ') "

bad=""
[ "$CLAUDE_DIR/rules/gh44" -ef "$BRAIN/rules" ] || bad="$bad rules"
for skill in "$BRAIN"/skills/*/*/; do
  [ -d "$skill" ] || continue
  name="$(basename "$skill")"
  case "$off" in *" ${name#gh44-} "*) continue ;; esac
  [ "$CLAUDE_DIR/skills/$name" -ef "$skill" ] || bad="$bad $name"
done
for agent in "$BRAIN"/agents/*.md; do
  [ -f "$agent" ] || continue
  [ "$CLAUDE_DIR/agents/$(basename "$agent")" -ef "$agent" ] || bad="$bad $(basename "$agent" .md)"
done
result "rules, skills and agents linked" "$bad" "Run install.sh"

bad=""
if [ -f "$UPSTREAM" ]; then
  while read -r repo skill _; do
    case "$repo" in "" | "#"*) continue ;; esac
    case "$off" in *" $skill "*) continue ;; esac
    [ -f "$CLAUDE_DIR/skills/$skill/SKILL.md" ] || bad="$bad $skill"
  done < <(tr -d '\r' < "$UPSTREAM")
fi
result "upstream skills installed" "$bad" "Check the network, then run install.sh"

bad=""
for hook in "${HOOKS[@]}"; do
  read -r _ script _ option <<< "$hook"
  [ -z "$option" ] || is_on "$option" || continue
  jq -e --arg suffix "/hooks/$script" '[.. | objects | select((.command? // "") | endswith($suffix))] | length > 0' "$SETTINGS" > /dev/null 2>&1 \
    && [ -x "$BRAIN/hooks/$script" ] && bash -n "$BRAIN/hooks/$script" 2> /dev/null || bad="$bad $script"
done
result "hooks registered and runnable" "$bad" "Run install.sh"

bad=""
for rule in "${PERMISSIONS[@]}"; do
  has_permission "$rule" || bad="$bad $rule"
done
result "permission rules in settings.json" "$bad" "Run install.sh"

if [ -f "$BRAIN/lint/package.json" ] && is_on lint; then
  bad=" ESLint does not run"
  sample="$(mktemp -d)"
  # The lint rules ban enums, so a working linter always reports this file.
  printf 'export enum Sample {\n  One,\n}\n' > "$sample/sample.ts"
  node "$BRAIN/lint/run.mjs" "$sample/sample.ts" 2> /dev/null | jq -e 'length > 0' > /dev/null 2>&1 && bad=""
  rm -rf "$sample"
  result "lint finds a planted problem" "$bad" "Install Node and pnpm, delete lint/node_modules, run install.sh"
fi

if ! command -v gh > /dev/null; then
  printf '      %s!%s GitHub: gh is missing, the PR and review skills need it (https://cli.github.com)\n' "$yellow" "$reset"
elif ! gh auth token > /dev/null 2>&1; then
  printf '      %s!%s GitHub: not logged in, the PR and review skills need it: gh auth login\n' "$yellow" "$reset"
else
  printf '      %s✓%s GitHub login found\n' "$green" "$reset"
fi

[ "$problems" -eq 0 ]
