#!/usr/bin/env bash
# PostToolUse hook: after an edit or shell command touches ~/.config/herdr-app, tells Claude
# to record the change in the gh44-omnia repo, so its install.sh rebuilds the same setup.
set -euo pipefail
HERDR_CONFIG=".config/herdr-app"

command -v jq > /dev/null || exit 0
input="$(cat)"
target="$(jq -r '(.tool_input.file_path // "") + " " + (.tool_input.command // "")' <<< "$input")"
case "$target" in *"$HERDR_CONFIG"*) ;; *) exit 0 ;; esac

jq -n '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext:
  "This changed the Herdr setup. Record it in the gh44-omnia repo (beside gh44-brain) so its install.sh rebuilds it: own mod in mods/<name> (install.sh links it); a mod with its own installer as `<owner/repo> <mod prefix>` in plugins.txt; install mods into the gh44-omnia layout. Run sync.sh until it passes, then commit and push."}}'
