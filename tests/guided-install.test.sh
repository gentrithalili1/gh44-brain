#!/usr/bin/env bash
# The questions install.sh asks in a terminal, and the answers it remembers.
set -euo pipefail
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { echo "FAIL: $1" >&2; exit 1; }
command -v python3 > /dev/null || { echo "SKIP guided-install: python3 is missing"; exit 0; }
cd /
# npx, gh, node and pnpm are stand-ins, so no test reaches the network or a real account.
bin="$(mktemp -d)"
ln -s "$BRAIN/tests/fake-npx" "$bin/npx"
printf '#!/bin/sh\necho "$@" >> "$HOME/gh.log"\n[ "$1 $2" != "repo fork" ] || { git remote rename origin upstream && git remote add origin "$FORK"; }\n' > "$bin/gh"
printf '#!/bin/sh\n' > "$bin/pnpm"
chmod +x "$bin/gh" "$bin/pnpm"
export PATH="$bin:$PATH"
owner_line="- I'm Gentrit, a senior frontend engineer working mostly in React and TypeScript"

copy="" choices=""
# fresh: a new home and a brain clone whose origin refuses pushes.
fresh() {
  export HOME="$(mktemp -d)"
  copy="$(mktemp -d)/brain" choices="$HOME/.claude/.gh44-brain.json"
  mkdir -p "$copy"
  cp -R "$BRAIN"/CLAUDE.md "$BRAIN"/rules "$BRAIN"/install.sh "$BRAIN"/uninstall.sh "$BRAIN"/hooks "$BRAIN"/lib "$BRAIN"/skills "$BRAIN"/agents "$BRAIN"/upstream-skills.txt "$copy"/
  printf '%s\n' "# Who am I" "" "$owner_line" > "$copy/CLAUDE.md"
  git -C "$copy" init -q -b main && git -C "$copy" add -A && git -C "$copy" -c user.name=t -c user.email=t@t commit -qm init
  git -C "$copy" remote add origin /nowhere/gentrithalili1/gh44-brain.git
}
# guided [FLAG] -- PROMPT ANSWER...: runs install.sh in a terminal and answers each prompt in order.
guided() {
  python3 "$BRAIN/tests/answer-prompts.py" "$copy/install.sh" "$@" > "$HOME/out.log" 2>&1 || fail "guided run ended with $?: $(cat "$HOME/out.log")"
}
# The last row of the menu: once it shows, the menu waits for keys.
MENU="lint  " LEARN="Only this machine" WHO="Who are you?" GO="Go? "

# Skipping skills, learning on this machine only, saying who you are
fresh
guided -- "$MENU" "keys:space up up space enter" "$LEARN" "keys:down enter" "$WHO" 'Ana, C:\new & co' "$GO" ""
jq -e '.learning == "local" and .options.impeccable == false and .options["improve-codebase-architecture"] == false
  and .options["wait-what"] == true and .options.lint == true' "$choices" > /dev/null || fail "choices wrong: $(cat "$choices")"
[ ! -e "$HOME/.claude/skills/impeccable" ] || fail "impeccable installed though it is off"
[ -f "$HOME/.claude/skills/wait-what/SKILL.md" ] && [ -f "$HOME/.claude/skills/grilling/SKILL.md" ] || fail "wanted skills missing"
[ ! -e "$HOME/.claude/skills/gh44-improve-codebase-architecture" ] || fail "wrapper linked without the skill it wraps"
grep -qxF -- '- Ana, C:\new & co' "$copy/CLAUDE.md" || fail "introduction wrong: $(cat "$copy/CLAUDE.md")"

grep -q "/[0-9]* grilling" "$HOME/out.log" || fail "no progress shown while installing skills"

# The answers are remembered: no question, nothing changes, with a terminal or without
guided --
grep -q "Up to date" "$HOME/out.log" || fail "second run was not a no-op: $(cat "$HOME/out.log")"
"$copy/install.sh" --yes | grep -q "Up to date" || fail "--yes did not use the saved answers"
[ ! -e "$HOME/.claude/skills/impeccable" ] || fail "--yes installed a skill that is off"

# The weekly update leaves skills that are off alone
rm "$HOME/npx.log"
"$copy/hooks/update-upstream.sh" --now
grep -q -- "-s wait-what" "$HOME/npx.log" || fail "update skipped a wanted skill"
grep -q -- "-s improve-codebase-architecture" "$HOME/npx.log" && fail "weekly update brought back a skill that is off"

# --reconfigure turns skills back on, and off again, with everything they added
guided --reconfigure -- "$MENU" "keys:space up up space enter" "$LEARN" "keys:down enter" "$GO" y
[ -d "$HOME/.claude/skills/impeccable" ] && [ -L "$HOME/.claude/skills/gh44-improve-codebase-architecture" ] || fail "turned on but not installed"
guided --reconfigure -- "$MENU" "keys:space down space down down space down space enter" "$LEARN" "keys:down enter" "$GO" y
for gone in skills/impeccable agents/impeccable-documenter.md skills/wait-what skills/improve-codebase-architecture skills/gh44-improve-codebase-architecture; do
  [ ! -e "$HOME/.claude/$gone" ] || fail "$gone left after turning it off"
done
grep -qE 'impeccable|check-code|check-changed' "$HOME/.claude/settings.json" && fail "hooks left after turning them off"

# A skill added to the list later is the only reason to ask again
echo "owner/repo brand-new manual optional A new skill" >> "$copy/upstream-skills.txt"
guided -- "$MENU" keys:enter "$GO" ""
jq -e '.options["brand-new"] == true and .options.impeccable == false' "$choices" > /dev/null || fail "new option lost old answers: $(cat "$choices")"

# --check names what is broken
"$copy/install.sh" --check > /dev/null || fail "check should pass"
rm "$HOME/.claude/skills/gh44-learn" && rm -r "$HOME/.claude/skills/grilling"
message="$("$copy/install.sh" --check)" && fail "check should fail"
echo "$message" | grep -q "gh44-learn" && echo "$message" | grep -q "grilling" || fail "check should name both: $message"

"$copy/uninstall.sh" > /dev/null
[ ! -e "$choices" ] || fail "uninstall left the answers"

# Answering no installs nothing
fresh
guided -- "$MENU" keys:enter "$LEARN" "keys:down enter" "$WHO" "" "$GO" n
[ ! -e "$HOME/.claude" ] || fail "installed after a no"

# Learning in a fork: origin becomes the fork and the branch pushes there
fresh
export FORK="$(mktemp -d)/fork.git"
git init -q --bare "$FORK"
guided -- "$MENU" keys:enter "$LEARN" keys:enter "$WHO" "" "$GO" ""
[ "$(git -C "$copy" remote get-url origin)" = "$FORK" ] && [ "$(git -C "$copy" config branch.main.remote)" = origin ] || fail "branch does not push to the fork"
jq -e '.learning == "push"' "$choices" > /dev/null || fail "fork not saved as push: $(cat "$choices")"

# Push access: no learning question. Own CLAUDE.md: no introduction
fresh
git -C "$copy" remote set-url origin "$FORK"
mkdir -p "$HOME/.claude" && echo mine > "$HOME/.claude/CLAUDE.md"
guided -- "$MENU" keys:enter "$GO" ""
[ "$(cat "$HOME/.claude/CLAUDE.md")" = mine ] || fail "own CLAUDE.md changed"

echo "PASS guided-install"
