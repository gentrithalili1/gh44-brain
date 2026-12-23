#!/usr/bin/env bash
set -euo pipefail
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { echo "FAIL: $1" >&2; exit 1; }
export HOME="$(mktemp -d)"
brain="$(mktemp -d)/my brain"
mkdir -p "$brain/hooks" "$HOME/.claude/skills"
cp "$BRAIN/hooks/update-upstream.sh" "$brain/hooks/"
cp "$BRAIN/install.sh" "$brain/"
printf '# comment\nowner/repo same\nowner/repo moved\r\nowner/repo typed manual\nowner/repo own cli\n' > "$brain/upstream-skills.txt"
HOOK="$brain/hooks/update-upstream.sh"
state="$HOME/.claude/.gh44-upstream"

# npx stands in for the skills CLI: installs the version in $HOME/version, or fails for the skill in $HOME/broken.
bin="$(mktemp -d)"
cat > "$bin/npx" <<'NPX'
#!/bin/sh
echo "$@" >> "$HOME/npx.log"
for skill; do :; done
[ "$skill" = "$(cat "$HOME/broken" 2> /dev/null)" ] && exit 1
body=v1
[ "$skill" = same ] || body="$(cat "$HOME/version")"
rm -rf "$HOME/.claude/skills/$skill" && mkdir -p "$HOME/.claude/skills/$skill"
printf -- '---\nname: %s\n---\n%s\n' "$skill" "$body" > "$HOME/.claude/skills/$skill/SKILL.md"
NPX
chmod +x "$bin/npx"
export PATH="$bin:$PATH"

echo v1 > "$HOME/version"
"$HOOK" --now
grep -qx -- "-y skills@[0-9.]* add owner/repo -g -a claude-code --copy -y -s moved" "$HOME/npx.log" || fail "wrong install command: $(cat "$HOME/npx.log")"
grep -q -- "-s own" "$HOME/npx.log" && fail "updated a cli skill"
grep -qx 'disable-model-invocation: true' "$HOME/.claude/skills/typed/SKILL.md" || fail "manual flag not set"
[ "$(cat "$state.due")" -gt $(($(date +%s) + 6 * 86400)) ] || fail "next update should be a week away"
rm "$state.report"

# Not due: silent, no update
rm "$HOME/npx.log"
[ -z "$("$HOOK")" ] || fail "should be silent when not due"
[ ! -e "$HOME/npx.log" ] || fail "updated before it was due"

# Unchanged skills are not reported, even with the manual flag set again
"$HOOK" --now
[ ! -e "$state.report" ] || fail "reported without a change: $(cat "$state.report")"

# Due: updates in the background, the next session reports the change once
echo v2 > "$HOME/version"
echo 0 > "$state.due"
"$HOOK"
for _ in $(seq 50); do [ -e "$state.report" ] && [ "$(cat "$state.due")" -gt $(($(date +%s) + 6 * 86400)) ] && break; sleep 0.1; done
"$HOOK" | grep -q "updated: moved typed\." || fail "change not reported"
grep -q '^+v2' "$state.diff" || fail "diff missing the change"
[ -z "$("$HOOK")" ] || fail "reported twice"

# A failure keeps the installed skill, is reported, and is due again in a day
echo moved > "$HOME/broken"
"$HOOK" --now
grep -q "not updated: moved\." "$state.report" || fail "failure not reported"
grep -q v2 "$HOME/.claude/skills/moved/SKILL.md" || fail "failed update lost the skill"
[ "$(cat "$state.due")" -lt $(($(date +%s) + 2 * 86400)) ] || fail "failed update should be due again in a day"

echo "PASS update-upstream"
