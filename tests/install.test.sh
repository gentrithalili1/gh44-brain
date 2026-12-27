#!/usr/bin/env bash
set -euo pipefail
BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { echo "FAIL: $1" >&2; exit 1; }
cd /
# npx stands in for the skills CLI, so no test reaches the network.
stubbin="$(mktemp -d)"
ln -s "$BRAIN/tests/fake-npx" "$stubbin/npx"
export PATH="$stubbin:$PATH"

# Existing settings with a plugin hook on the same event
export HOME="$(mktemp -d)"
mkdir -p "$HOME/.claude"
echo '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"plugin.sh"}]}]}}' > "$HOME/.claude/settings.json"
"$BRAIN/install.sh" > /dev/null
[ "$(readlink "$HOME/.claude/CLAUDE.md")" = "$BRAIN/CLAUDE.md" ] || fail "CLAUDE.md not linked"
[ "$(readlink "$HOME/.claude/skills/gh44-learn")" = "$BRAIN/skills/meta/gh44-learn" ] || fail "learn not linked"
[ -d "$HOME/.claude/rules" ] && [ ! -L "$HOME/.claude/rules" ] || fail "rules must be a real folder"
[ "$(readlink "$HOME/.claude/rules/gh44")" = "$BRAIN/rules" ] || fail "brain rules not linked as rules/gh44"
[ -f "$HOME/.claude/rules/gh44/communication.md" ] || fail "brain rule file not visible"
# Files other tools put next to the brain's links stay there, and never reach the brain
mkdir -p "$HOME/.claude/rules/other-tool" "$HOME/.claude/skills/other-skill"
echo kept > "$HOME/.claude/rules/other-tool/rule.md"
echo kept > "$HOME/.claude/rules/loose-rule.md"
echo kept > "$HOME/.claude/skills/other-skill/SKILL.md"
echo kept > "$HOME/.claude/agents/other-agent.md"
"$BRAIN/install.sh" > /dev/null
for file in rules/other-tool/rule.md rules/loose-rule.md skills/other-skill/SKILL.md agents/other-agent.md; do
  [ "$(cat "$HOME/.claude/$file")" = kept ] || fail "reinstall touched $file of another tool"
done
for leaked in rules/other-tool rules/loose-rule.md skills/other-skill agents/other-agent.md; do
  [ ! -e "$BRAIN/$leaked" ] || fail "$leaked of another tool leaked into the brain"
done

# Old layouts are replaced (own HOME, so the checks below keep this one)
(
  export HOME="$(mktemp -d)"
  mkdir -p "$HOME/.claude" && ln -s "$BRAIN/rules" "$HOME/.claude/rules"
  "$BRAIN/install.sh" > /dev/null
  [ -d "$HOME/.claude/rules" ] && [ ! -L "$HOME/.claude/rules" ] || fail "old folder link not replaced"
  [ "$(readlink "$HOME/.claude/rules/gh44")" = "$BRAIN/rules" ] || fail "old folder link: brain rules not linked"
  rm "$HOME/.claude/rules/gh44"
  ln -s "$BRAIN/rules/code.md" "$HOME/.claude/rules/code.md"
  "$BRAIN/install.sh" > /dev/null
  [ ! -L "$HOME/.claude/rules/code.md" ] || fail "old per-file link left"
  [ "$(readlink "$HOME/.claude/rules/gh44")" = "$BRAIN/rules" ] || fail "old per-file links: brain rules not linked"
)
[ "$(readlink "$HOME/.claude/skills/gh44-debug")" = "$BRAIN/skills/build/gh44-debug" ] || fail "debug not linked"
for reviewer in code security ux ui; do
  [ "$(readlink "$HOME/.claude/agents/gh44-$reviewer-reviewer.md")" = "$BRAIN/agents/gh44-$reviewer-reviewer.md" ] || fail "$reviewer reviewer agent not linked"
done
jq -e --arg c "$BRAIN/hooks/budget-check.sh" --arg u "$BRAIN/hooks/update-upstream.sh" \
  '[.hooks.SessionStart[].hooks[].command] == ["plugin.sh", $c, $u]' "$HOME/.claude/settings.json" > /dev/null \
  || fail "hooks wrong: $(cat "$HOME/.claude/settings.json")"
ls "$HOME/.claude/" | grep -q 'settings.json.bak.' || fail "no backup"
jq -e --arg c "$BRAIN/hooks/capture-corrections.sh" \
  '[.hooks.UserPromptSubmit[].hooks[].command][0] == $c' "$HOME/.claude/settings.json" > /dev/null || fail "capture hook missing"
jq -e --arg c "$BRAIN/hooks/check-code.sh" \
  '.hooks.PostToolUse == [{matcher: "Edit|Write|MultiEdit", hooks: [{type: "command", command: $c}]}]' "$HOME/.claude/settings.json" > /dev/null \
  || fail "post-tool hooks wrong: $(jq -c '.hooks.PostToolUse' "$HOME/.claude/settings.json")"
jq -e --arg m "$BRAIN/hooks/mark-turn.sh" --arg s "$BRAIN/hooks/check-changed.sh" \
  '[.hooks.UserPromptSubmit[].hooks[].command][1] == $m and [.hooks.Stop[].hooks[].command][1] == $s' "$HOME/.claude/settings.json" > /dev/null \
  || fail "turn hooks missing: $(jq -c '.hooks' "$HOME/.claude/settings.json")"

grep -qx -- "-y skills@1.7.2 add mattpocock/skills -g -a claude-code --copy -y -s grilling" "$HOME/npx.log" || fail "grilling not installed: $(cat "$HOME/npx.log")"
[ -f "$HOME/.claude/skills/grilling/SKILL.md" ] && [ ! -L "$HOME/.claude/skills/grilling" ] || fail "grilling not copied"
[ -f "$HOME/.claude/skills/handoff/SKILL.md" ] || fail "handoff not copied"
grep -qx -- "-y impeccable@4.13.20 install -y --providers=claude --scope=global" "$HOME/npx.log" || fail "impeccable not installed: $(cat "$HOME/npx.log")"
grep -qx 'disable-model-invocation: true' "$HOME/.claude/skills/diagnosing-bugs/SKILL.md" || fail "manual skill can still auto-run"
grep -q 'disable-model-invocation' "$HOME/.claude/skills/grilling/SKILL.md" && fail "auto skill made manual"
grep -lF impeccable "$HOME"/.claude/settings.json.bak.* > /dev/null && fail "settings backed up after impeccable changed them"

# Second run changes nothing
"$BRAIN/install.sh" | grep -q "Up to date" || fail "second run was not a no-op"
[ "$(wc -l < "$HOME/npx.log")" -eq "$(grep -cv '^#' "$BRAIN/upstream-skills.txt")" ] || fail "installed upstream skills again: $(cat "$HOME/npx.log")"
jq -e '[.hooks.SessionStart, .hooks.UserPromptSubmit, .hooks.PreToolUse, .hooks.PostToolUse, .hooks.Stop | length] == [3, 2, 0, 1, 2]' "$HOME/.claude/settings.json" > /dev/null || fail "hook duplicated"

# Permission rules: added once, next to the user's own; a retired one is dropped
(
  export HOME="$(mktemp -d)"
  mkdir -p "$HOME/.claude"
  echo '{"permissions":{"allow":["Bash(ls)"],"deny":["Bash(mine)","Bash(git clean *)"]}}' > "$HOME/.claude/settings.json"
  "$BRAIN/install.sh" > /dev/null
  jq -e '.permissions.allow == ["Bash(ls)"] and .permissions.ask == ["Bash(gh pr merge *)"] and .permissions.deny[0] == "Bash(mine)"
    and (.permissions.deny | index("Bash(git reset *--hard*)") != null and length == (unique | length))' "$HOME/.claude/settings.json" > /dev/null \
    || fail "permission rules wrong: $(jq -c .permissions "$HOME/.claude/settings.json")"
  "$BRAIN/install.sh" | grep -q "Up to date" || fail "permission rules added twice"
  jq '.permissions.deny += ["Bash(retired)"]' "$HOME/.claude/settings.json" > "$HOME/s.json" && mv "$HOME/s.json" "$HOME/.claude/settings.json"
  echo "deny Bash(retired)" >> "$HOME/.claude/.gh44-brain-permissions"
  "$BRAIN/install.sh" > /dev/null
  jq -e '.permissions.deny | index("Bash(retired)") == null and index("Bash(mine)") != null' "$HOME/.claude/settings.json" > /dev/null || fail "retired deny rule left"
  "$BRAIN/uninstall.sh" > /dev/null
  jq -e '.permissions == {"allow":["Bash(ls)"],"deny":["Bash(mine)","Bash(git clean *)"]}' "$HOME/.claude/settings.json" > /dev/null \
    || fail "uninstall changed the user's rules: $(jq -c .permissions "$HOME/.claude/settings.json")"
)

# A failed impeccable install is not recorded as ours
(
  export HOME="$(mktemp -d)"
  touch "$HOME/impeccable-fails"
  "$BRAIN/install.sh" > /dev/null 2>&1
  [ ! -e "$HOME/.claude/.gh44-brain-cli-skills" ] || fail "failed impeccable install recorded"
)

# A retired hook is dropped from settings
jq --arg c "$BRAIN/hooks/herdr-sync.sh" '.hooks.PreToolUse = [{matcher: "Edit", hooks: [{type: "command", command: $c}]}]' "$HOME/.claude/settings.json" > "$HOME/s.json" && mv "$HOME/s.json" "$HOME/.claude/settings.json"
"$BRAIN/install.sh" > /dev/null
jq -e '.hooks.PreToolUse == null' "$HOME/.claude/settings.json" > /dev/null || fail "retired hook left in settings"

# No settings.json yet
export HOME="$(mktemp -d)"
"$BRAIN/install.sh" > /dev/null
jq -e '.hooks.SessionStart | length == 2' "$HOME/.claude/settings.json" > /dev/null || fail "settings not created"

# Real files are never overwritten
export HOME="$(mktemp -d)"
mkdir -p "$HOME/.claude/skills/gh44-learn"
if "$BRAIN/install.sh" > /dev/null 2>&1; then fail "should refuse real skill dir"; fi
[ -d "$HOME/.claude/skills/gh44-learn" ] && [ ! -L "$HOME/.claude/skills/gh44-learn" ] || fail "real skill dir changed"

# The user's own CLAUDE.md stays, and the rest is installed
export HOME="$(mktemp -d)"
mkdir -p "$HOME/.claude"
echo mine > "$HOME/.claude/CLAUDE.md"
message="$("$BRAIN/install.sh")" || fail "install beside the user's CLAUDE.md failed"
echo "$message" | grep -q "kept your own CLAUDE.md" || fail "should say it kept CLAUDE.md"
[ "$(cat "$HOME/.claude/CLAUDE.md")" = mine ] && [ ! -L "$HOME/.claude/CLAUDE.md" ] || fail "real CLAUDE.md changed"
[ "$(readlink "$HOME/.claude/rules/gh44")" = "$BRAIN/rules" ] || fail "rules not linked beside the user's CLAUDE.md"
"$BRAIN/install.sh" --check > /dev/null || fail "check should pass with the user's own CLAUDE.md"

# A conflict stops the run before anything is linked
export HOME="$(mktemp -d)"
mkdir -p "$HOME/.claude/skills/gh44-learn"
"$BRAIN/install.sh" > /dev/null 2>&1 || true
[ ! -e "$HOME/.claude/CLAUDE.md" ] || fail "linked CLAUDE.md before failing on conflict"

# A link to another location is reported with its target
export HOME="$(mktemp -d)"
mkdir -p "$HOME/.claude/skills" "$HOME/other"
ln -s "$HOME/other" "$HOME/.claude/skills/gh44-learn"
message="$("$BRAIN/install.sh" 2>&1 || true)"
echo "$message" | grep -q "links to $HOME/other," || fail "conflict message lacks link target"

# Links left by an old brain location that no longer exists are replaced
export HOME="$(mktemp -d)"
mkdir -p "$HOME/.claude/skills"
ln -s /gone/brain/CLAUDE.md "$HOME/.claude/CLAUDE.md"
ln -s /gone/brain/skills/gh44-learn "$HOME/.claude/skills/gh44-learn"
"$BRAIN/install.sh" > /dev/null 2>&1 || fail "dangling links from an old location should be replaced"
[ "$(readlink "$HOME/.claude/CLAUDE.md")" = "$BRAIN/CLAUDE.md" ] || fail "CLAUDE.md not relinked"
[ "$(readlink "$HOME/.claude/skills/gh44-learn")" = "$BRAIN/skills/meta/gh44-learn" ] || fail "learn not relinked"

# Brain path with a space, then moved: hook runs, and the old hook is replaced
export HOME="$(mktemp -d)"
spaced="$(mktemp -d)/my brain"
mkdir -p "$spaced" && cp -R "$BRAIN"/CLAUDE.md "$BRAIN"/rules "$BRAIN"/install.sh "$BRAIN"/hooks "$BRAIN"/lib "$BRAIN"/skills "$spaced"/
"$spaced/install.sh" > /dev/null
command="$(jq -r '.hooks.SessionStart[0].hooks[0].command' "$HOME/.claude/settings.json")"
seq 161 > "$HOME/big.md"
bash -c "$command $HOME/big.md $HOME/no-rules" | grep -q "161 lines" || fail "hook command breaks on a path with a space"
moved="$(mktemp -d)/moved"
mv "$spaced" "$moved"
rm "$HOME/.claude/CLAUDE.md" && rm -rf "$HOME/.claude/rules" "$HOME/.claude/skills/"*
"$moved/install.sh" > /dev/null
jq -e --arg c "$moved/hooks/budget-check.sh" --arg u "$moved/hooks/update-upstream.sh" '[.hooks.SessionStart[].hooks[].command] == [$c, $u]' "$HOME/.claude/settings.json" > /dev/null \
  || fail "moved brain left a stale hook: $(jq -c '.hooks' "$HOME/.claude/settings.json")"

# Removed skills leave no dangling links
export HOME="$(mktemp -d)"
copy="$(mktemp -d)/brain"
mkdir -p "$copy" && cp -R "$BRAIN"/CLAUDE.md "$BRAIN"/rules "$BRAIN"/install.sh "$BRAIN"/hooks "$BRAIN"/lib "$BRAIN"/skills "$BRAIN"/agents "$copy"/
"$copy/install.sh" > /dev/null
rm -rf "$copy/skills/build/gh44-debug" "$copy/agents/gh44-verifier.md"
"$copy/install.sh" > /dev/null
[ ! -L "$HOME/.claude/skills/gh44-debug" ] || fail "dangling skill link left behind"
[ ! -L "$HOME/.claude/agents/gh44-verifier.md" ] || fail "dangling agent link left behind"

# The single reviewer of an older install is replaced by the four that took over
rm "$copy"/agents/gh44-*-reviewer.md
echo old > "$copy/agents/gh44-reviewer.md"
"$copy/install.sh" > /dev/null
[ -e "$HOME/.claude/agents/gh44-reviewer.md" ] && [ ! -L "$HOME/.claude/agents/gh44-ux-reviewer.md" ] || fail "older install not set up"
rm "$copy/agents/gh44-reviewer.md"
cp "$BRAIN"/agents/gh44-*-reviewer.md "$copy/agents/"
"$copy/install.sh" > /dev/null
[ ! -L "$HOME/.claude/agents/gh44-reviewer.md" ] || fail "old reviewer link left behind"
for reviewer in code security ux ui; do
  [ "$(readlink "$HOME/.claude/agents/gh44-$reviewer-reviewer.md")" = "$copy/agents/gh44-$reviewer-reviewer.md" ] || fail "$reviewer reviewer not linked over an older install"
done

ln -s /elsewhere/skill "$HOME/.claude/skills/foreign"
"$copy/install.sh" > /dev/null
[ -L "$HOME/.claude/skills/foreign" ] || fail "removed a link that is not ours"

# Missing tools are installed with Homebrew
export HOME="$(mktemp -d)"
fakebin="$(mktemp -d)"
for tool in readlink basename dirname; do ln -s "$(command -v "$tool")" "$fakebin/$tool"; done
cat > "$fakebin/brew" <<BREW
#!/bin/sh
echo "\$@" > "$fakebin/brew.log"
ln -s "$(command -v jq)" "$fakebin/jq"
BREW
chmod +x "$fakebin/brew"
PATH="$fakebin:/bin" "$BRAIN/install.sh" > /dev/null 2>&1 || fail "install with brew failed"
[ "$(cat "$fakebin/brew.log")" = "install jq" ] || fail "brew not asked for jq: $(cat "$fakebin/brew.log" 2>/dev/null)"

# Lint packages are installed with pnpm when missing
export HOME="$(mktemp -d)"
lintbrain="$(mktemp -d)/brain"
mkdir -p "$lintbrain/lint"
cp -R "$BRAIN"/CLAUDE.md "$BRAIN"/rules "$BRAIN"/install.sh "$BRAIN"/hooks "$BRAIN"/lib "$BRAIN"/skills "$lintbrain"/
cp "$BRAIN/lint/package.json" "$BRAIN/lint/pnpm-lock.yaml" "$lintbrain/lint/"
pnpmbin="$(mktemp -d)"
ln -s "$(command -v jq)" "$pnpmbin/jq"
printf '#!/bin/sh\necho "$@" > "%s/pnpm.log"\n' "$pnpmbin" > "$pnpmbin/pnpm"
chmod +x "$pnpmbin/pnpm"
PATH="$pnpmbin:/usr/bin:/bin" "$lintbrain/install.sh" > /dev/null 2>&1 || fail "install with lint failed"
grep -q "install --dir $lintbrain/lint --frozen-lockfile" "$pnpmbin/pnpm.log" || fail "pnpm not run: $(cat "$pnpmbin/pnpm.log" 2>/dev/null)"

# Without Homebrew, missing tools stop the install with a hint
export HOME="$(mktemp -d)"
nobrew="$(mktemp -d)"
for tool in readlink basename dirname; do ln -s "$(command -v "$tool")" "$nobrew/$tool"; done
message="$(PATH="$nobrew:/bin" "$BRAIN/install.sh" 2>&1)" && fail "should fail without brew"
echo "$message" | grep -q "missing jq" || fail "hint should name jq: $message"
[ ! -e "$HOME/.claude/CLAUDE.md" ] || fail "linked before tools were ready"

# An upstream skill already present is left alone
export HOME="$(mktemp -d)"
mkdir -p "$HOME/.claude/skills/grilling"
echo mine > "$HOME/.claude/skills/grilling/SKILL.md"
"$BRAIN/install.sh" > /dev/null
[ "$(cat "$HOME/.claude/skills/grilling/SKILL.md")" = mine ] || fail "existing grilling replaced"
grep -q -- "-s grilling" "$HOME/npx.log" && fail "installed grilling over an existing one"

# Without npx, upstream skills are skipped with a hint and the rest installs
export HOME="$(mktemp -d)"
nonpx="$(mktemp -d)"
for tool in readlink basename dirname jq uname tr; do ln -s "$(command -v "$tool")" "$nonpx/$tool"; done
message="$(PATH="$nonpx:/bin" "$BRAIN/install.sh" 2>&1)" || fail "install without npx failed: $message"
echo "$message" | grep -q "npx is missing" || fail "hint should name npx: $message"
[ "$(readlink "$HOME/.claude/CLAUDE.md")" = "$BRAIN/CLAUDE.md" ] || fail "CLAUDE.md not linked without npx"

echo "PASS install"
