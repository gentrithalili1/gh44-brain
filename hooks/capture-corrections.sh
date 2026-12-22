#!/usr/bin/env bash
# UserPromptSubmit hook: when a short prompt opens with a correction keyword, appends it to
# inbox.md for the next /gh44-learn review and tells Claude it is saved.
# Corrections are short and lead with the keyword; anything else is a task, not a lesson.
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INBOX="$BRAIN/inbox.md"
max_length=100
[ -f "$INBOX" ] && command -v jq > /dev/null || exit 0

input="$(cat)"
prompt="$(jq -r '.prompt // empty' <<< "$input" | tr '\n\r\t' '   ' | tr -s ' ' | sed 's/^ *//; s/ *$//')"
[ -n "$prompt" ] && [ "${#prompt}" -le "$max_length" ] || exit 0

pattern="^(no,? )?(i prefer|don'?t|never|always|stop|prefer|not like this)([^a-z]|$)"
grep -qiE "$pattern" <<< "$prompt" || exit 0

repo="$(basename "$(jq -r '.cwd // empty' <<< "$input")")"
item="- $(date +%Y-%m-%d) | ${repo:-unknown} | $prompt"
printf '%s\n' "$item" >> "$INBOX"

jq -n --arg item "$item" --arg inbox "$INBOX" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit",
  additionalContext: ("This prompt reads like a correction, so it is saved to " + $inbox + " for the next /gh44-learn review: " + $item + ". Do what it asks; write no rule now.")}}'
exit 0
