#!/usr/bin/env bash
# SessionStart hook: once a week, reinstalls the skills in upstream-skills.txt from their repositories in the
# background. The next session start reports what changed, with a diff to read.
#   (no argument)    report the last update, start a new one when it is due
#   --now            update in the foreground
#   --apply-manual   only mark the `manual` skills as typed-only; prints how many changed (used by install.sh)
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDE_DIR="$HOME/.claude"
SKILLS="$CLAUDE_DIR/skills"
UPSTREAM="$BRAIN/upstream-skills.txt"
DUE="$CLAUDE_DIR/.gh44-upstream.due"
REPORT="$CLAUDE_DIR/.gh44-upstream.report"
DIFF="$CLAUDE_DIR/.gh44-upstream.diff"
CHOICES="$CLAUDE_DIR/.gh44-brain.json"
DAY=86400
WEEK=$((7 * DAY))

# Prints "<repository> <skill> <mode>" per line, without the cli skills, which have their own updater, and the ones the user turned off. Strips CR, so a CRLF checkout still reads clean names.
list_upstream() {
  [ -f "$UPSTREAM" ] || return 0
  tr -d '\r' < "$UPSTREAM" | while read -r repo skill mode _; do
    case "$repo" in "" | "#"*) continue ;; esac
    [ "$mode" != cli ] || continue
    [ -f "$CHOICES" ] && jq -e --arg skill "$skill" '.options[$skill] == false' "$CHOICES" > /dev/null 2>&1 && continue
    echo "$repo $skill $mode"
  done
}

# An install restores the original frontmatter, so the manual flag is set again after each one.
apply_manual() {
  local changed=0 file skill mode
  while read -r _ skill mode; do
    [ "$mode" = manual ] || continue
    file="$SKILLS/$skill/SKILL.md"
    [ -f "$file" ] && [ "$(head -n 1 "$file")" = "---" ] || continue
    grep -qx 'disable-model-invocation: true' "$file" && continue
    awk 'NR == 1 { print; print "disable-model-invocation: true"; front = 1; next }
      front && /^---$/ { front = 0 }
      front && /^disable-model-invocation:/ { next }
      { print }' "$file" > "$file.tmp" && mv "$file.tmp" "$file"
    changed=$((changed + 1))
  done < <(list_upstream)
  echo "$changed"
}

update() {
  local cli before repo skill updated="" failed=""
  # Claimed first, so sessions that open meanwhile do not start a second update. A failed one is due again in a day.
  echo $(($(date +%s) + DAY)) > "$DUE"
  cli="$(sed -n 's/^SKILLS_CLI="\(.*\)"$/\1/p' "$BRAIN/install.sh")"
  before="$(mktemp -d)"
  while read -r repo skill _; do
    [ -d "$SKILLS/$skill" ] && cp -RL "$SKILLS/$skill" "$before/$skill"
    npx -y "$cli" add "$repo" -g -a claude-code --copy -y -s "$skill" < /dev/null > /dev/null 2>&1 || failed="$failed $skill"
  done < <(list_upstream)
  apply_manual > /dev/null

  : > "$DIFF.tmp"
  while read -r _ skill _; do
    [ -d "$SKILLS/$skill" ] || continue
    mkdir -p "$before/$skill"
    diff -ruN "$before/$skill" "$SKILLS/$skill" >> "$DIFF.tmp" || updated="$updated $skill"
  done < <(list_upstream)
  rm -rf "$before"

  if [ -n "$updated" ]; then
    mv "$DIFF.tmp" "$DIFF"
    echo "gh44: upstream skills updated:$updated. Tell the user in one line; the diff is in $DIFF." >> "$REPORT"
  else
    rm -f "$DIFF.tmp"
  fi
  if [ -n "$failed" ]; then
    echo "gh44: upstream skills not updated:$failed. Tried again in a day; tell the user if this repeats." >> "$REPORT"
  else
    echo $(($(date +%s) + WEEK)) > "$DUE"
  fi
}

case "${1:-}" in
  --apply-manual) apply_manual ;;
  --now) update ;;
  *)
    if [ -f "$REPORT" ]; then
      cat "$REPORT"
      rm -f "$REPORT"
    fi
    due="$(cat "$DUE" 2> /dev/null)"
    if [ "$(date +%s)" -ge "${due:-0}" ] && command -v npx > /dev/null; then
      nohup "${BASH_SOURCE[0]}" --now < /dev/null > /dev/null 2>&1 &
    fi
    ;;
esac
exit 0
