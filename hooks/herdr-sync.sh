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
# Only the setup: Herdr writes runtime state (telemetry, view.json, .state) and its own type files (*.d.ts) beside it all the time.
# A link into gh44-omnia (repo or worktree) is already recorded there, even when another session repoints it.
# Herdr rewrites its built-in layouts at launch, within a second of creating its socket.
LAUNCH_WINDOW_SECONDS=5
mtime() { stat -c %Y "$1" 2> /dev/null || stat -f %m "$1" 2> /dev/null; }
launched=""
[ -e "$HERDR_DIR/herdr-app.sock" ] && launched="$(mtime "$HERDR_DIR/herdr-app.sock")"
changed=""
while IFS= read -r file; do
  [ -L "$HERDR_DIR/$file" ] && case "$(readlink "$HERDR_DIR/$file")" in */gh44-omnia/*) continue ;; esac
  if [ -n "$launched" ]; then
    since_launch=$(($(mtime "$HERDR_DIR/$file") - launched))
    [ "$since_launch" -ge 0 ] && [ "$since_launch" -le "$LAUNCH_WINDOW_SECONDS" ] && continue
  fi
  changed="$file" && break
done < <(cd "$HERDR_DIR" && find keys.json settings.json installed.json layouts mods -newer "$marker" \
  \( -type f -o -type l \) -not -path '*/.*' -not -name '*.bak*' -not -name '*.d.ts' -not -path '*/node_modules/*' -print 2> /dev/null || true)
[ -n "$changed" ] || exit 0
touch "$reminded"

jq -n '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext:
  "This changed the Herdr setup. Record it in the gh44-omnia repo (beside gh44-brain) so its install.sh rebuilds it: own mod in mods/<name> (install.sh links it); a mod with its own installer as `<owner/repo> <mod prefix>` in plugins.txt; install mods into the gh44-omnia layout. Run sync.sh until it passes, then commit and push."}}'
