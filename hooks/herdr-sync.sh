#!/usr/bin/env bash
# PostToolUse hook: once per turn, when a Herdr setup file (keys, settings, layouts, mods)
# under ~/.config/herdr-app changed during the turn (by any tool), tells Claude to record the change in the gh44-omnia repo, so its
# install.sh rebuilds the same setup. Uses the turn marker from mark-turn.sh.
set -euo pipefail
HERDR_DIR="${HERDR_DIR:-$HOME/.config/herdr-app}"

command -v jq > /dev/null || exit 0
[ -d "$HERDR_DIR" ] || exit 0
session="$(jq -r '.session_id // empty' | tr -cd 'A-Za-z0-9_-')"
marker="${TMPDIR:-/tmp}/gh44-turn-$session"
reminded="${TMPDIR:-/tmp}/gh44-herdr-$session"
[ -n "$session" ] && [ -f "$marker" ] || exit 0
[ -f "$reminded" ] && [ "$reminded" -nt "$marker" ] && exit 0
# Only the setup: Herdr writes runtime state (telemetry, view.json, .state) beside it all the time.
changed="$(cd "$HERDR_DIR" && find keys.json settings.json installed.json layouts mods -newer "$marker" \
  \( -type f -o -type l \) -not -path '*/.*' -not -name '*.bak*' -not -path '*/node_modules/*' -print -quit 2> /dev/null || true)"
[ -n "$changed" ] || exit 0
touch "$reminded"

jq -n '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext:
  "This changed the Herdr setup. Record it in the gh44-omnia repo (beside gh44-brain) so its install.sh rebuilds it: own mod in mods/<name> (install.sh links it); a mod with its own installer as `<owner/repo> <mod prefix>` in plugins.txt; install mods into the gh44-omnia layout. Run sync.sh until it passes, then commit and push."}}'
