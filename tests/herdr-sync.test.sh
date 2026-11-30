#!/usr/bin/env bash
set -euo pipefail
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOK="$BRAIN/hooks/herdr-sync.sh"
fail() { echo "FAIL: $1" >&2; exit 1; }
export TMPDIR="$(mktemp -d)" HERDR_DIR="$(mktemp -d)"
mkdir -p "$HERDR_DIR/layouts" "$HERDR_DIR/telemetry"; touch "$HERDR_DIR/keys.json" "$HERDR_DIR/telemetry/today.json"
run() { jq -n '{session_id: "s1", tool_name: "Bash", tool_input: {command: "echo .config/herdr-app"}}' | "$HOOK"; }

sleep 1; touch "$TMPDIR/gh44-turn-s1"
[ -z "$(run)" ] || fail "no herdr change this turn should be silent, even when the command names the path"

sleep 1; touch "$HERDR_DIR/telemetry/today.json" "$HERDR_DIR/layouts/.state"
[ -z "$(run)" ] || fail "runtime state should be silent"

touch "$HERDR_DIR/keys.json"
run | grep -q "gh44-omnia" || fail "herdr change this turn should remind"
[ -z "$(run)" ] || fail "should remind once per turn"

sleep 1; touch "$TMPDIR/gh44-turn-s1"; sleep 1; touch "$HERDR_DIR/layouts/main.json"
run | grep -q "sync.sh" || fail "a new turn with a change should remind again"
echo "ok herdr-sync"
