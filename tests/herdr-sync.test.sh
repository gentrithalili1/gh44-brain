#!/usr/bin/env bash
set -euo pipefail
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOK="$BRAIN/hooks/herdr-sync.sh"
fail() { echo "FAIL: $1" >&2; exit 1; }

out="$(jq -n '{tool_name: "Edit", tool_input: {file_path: "/Users/x/.config/herdr-app/layouts/main.toml"}}' | "$HOOK")"
grep -q "gh44-omnia" <<< "$out" || fail "edit under herdr-app should remind: $out"

out="$(jq -n '{tool_name: "Bash", tool_input: {command: "cp a ~/.config/herdr-app/keys.toml"}}' | "$HOOK")"
grep -q "sync.sh" <<< "$out" || fail "shell change under herdr-app should remind: $out"

out="$(jq -n '{tool_name: "Edit", tool_input: {file_path: "/repo/src/App.tsx"}}' | "$HOOK")"
[ -z "$out" ] || fail "other files should be silent: $out"

echo "ok herdr-sync"
