#!/usr/bin/env bash
# Uninstalls gh44-brain: removes its links, hooks and upstream skills from ~/.claude. With --remove-repo, also deletes
# this repository, but only when nothing would be lost. Safe to run again.
set -euo pipefail

BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
SETTINGS="$CLAUDE_DIR/settings.json"
UPSTREAM="$BRAIN/upstream-skills.txt"
SKILL_LOCK="$HOME/.agents/.skill-lock.json"
CLI_SKILLS="$CLAUDE_DIR/.gh44-brain-cli-skills"
REMOVE_REPO_FLAG="--remove-repo"
INBOX_MARKER="<!-- items below -->"
STEPS=4
changes=0

windows=false
case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*)
    windows=true
    # Git Bash rewrites path-like arguments (/hooks/x.sh) for native programs, so jq gets them as written;
    # only the trailing file argument is turned into a C:/ path jq.exe can open.
    jq() {
      local args=("$@")
      [ "$#" -gt 0 ] && [ -f "${args[$# - 1]}" ] && args[$# - 1]="$(cygpath -m "${args[$# - 1]}")"
      MSYS2_ARG_CONV_EXCL='*' command jq "${args[@]}"
    }
    ;;
esac

case "${1:-}" in
  "") remove_repo=false ;;
  "$REMOVE_REPO_FLAG") remove_repo=true ;;
  *)
    echo "usage: uninstall.sh [$REMOVE_REPO_FLAG]" >&2
    exit 1
    ;;
esac

if [ -t 1 ]; then
  bold=$'\033[1m' dim=$'\033[2m' green=$'\033[32m' red=$'\033[31m' reset=$'\033[0m'
else
  bold="" dim="" green="" red="" reset=""
fi
step() { printf '%s[%s/%s]%s %-8s ' "$dim" "$1" "$STEPS" "$reset" "$2"; }
ok() { printf '%s✓%s %s\n' "$green" "$reset" "$1"; }
failed() { printf '%s✗%s %s\n' "$red" "$reset" "$1"; }

printf '\n%sgh44-brain%s %s· uninstall%s\n\n' "$bold" "$reset" "$dim" "$reset"

# Check the repository before touching anything, so a refusal never leaves a half uninstall.
if [ "$remove_repo" = true ]; then
  problems=()
  if git -C "$BRAIN" rev-parse --git-dir > /dev/null 2>&1; then
    [ -z "$(git -C "$BRAIN" status --porcelain)" ] || problems+=("uncommitted changes")
    if ! git -C "$BRAIN" rev-parse --abbrev-ref '@{upstream}' > /dev/null 2>&1; then
      problems+=("no upstream branch to compare with")
    elif [ -n "$(git -C "$BRAIN" log '@{upstream}..HEAD' --oneline)" ]; then
      problems+=("commits not pushed")
    fi
  fi
  # inbox.md is gitignored, so its items exist nowhere else.
  if [ -f "$BRAIN/inbox.md" ] && sed -n "/$INBOX_MARKER/,\$p" "$BRAIN/inbox.md" | tail -n +2 | grep -q '[^[:space:]]'; then
    problems+=("items left in inbox.md (run /gh44-learn ingest)")
  fi
  if [ "${#problems[@]}" -gt 0 ]; then
    printf 'uninstall: not removing %s: %s\n' "$BRAIN" "$(IFS=,; echo "${problems[*]}" | sed 's/,/, /g')" >&2
    exit 1
  fi
fi

step 1 Links
unlinked=0
for link in "$CLAUDE_DIR/CLAUDE.md" "$CLAUDE_DIR/rules" "$CLAUDE_DIR"/rules/* "$CLAUDE_DIR"/skills/* "$CLAUDE_DIR"/agents/*; do
  [ -L "$link" ] || continue
  case "$(readlink "$link")" in
    "$BRAIN/CLAUDE.md" | "$BRAIN/rules" | "$BRAIN"/rules/* | "$BRAIN"/skills/* | "$BRAIN"/agents/*) rm "$link" && unlinked=$((unlinked + 1)) ;;
  esac
done
# Keeps ~/.claude/rules when other tools still keep files in it.
rmdir "$CLAUDE_DIR/rules" 2> /dev/null || true
# On Windows without symlinks, install.sh hard-links files and lists them here.
HARDLINKS="$CLAUDE_DIR/.gh44-brain-hardlinks"
if [ -f "$HARDLINKS" ]; then
  while IFS= read -r file; do
    [ -f "$file" ] && [ ! -L "$file" ] || continue
    if [ "$file" -ef "$BRAIN/${file#"$CLAUDE_DIR/"}" ]; then
      rm "$file"
    else
      # git replaced the brain side, so this copy may hold edits.
      mv -f "$file" "$file.bak"
      echo "uninstall: $file is no longer linked, kept as $file.bak" >&2
    fi
    unlinked=$((unlinked + 1))
  done < "$HARDLINKS"
  rm "$HARDLINKS"
fi
changes=$((changes + unlinked))
ok "$unlinked removed"

step 2 Hooks
removed=0
if [ -f "$SETTINGS" ]; then
  commands=()
  for script in "$BRAIN"/hooks/*.sh; do
    commands+=("$(printf '%q' "$script")")
    # install.sh writes C:/ paths on Windows.
    [ "$windows" = true ] && commands+=("$(printf '%q' "$(cygpath -m "$script")")")
  done
  commands_json="$(printf '%s\n' "${commands[@]}" | jq -R . | jq -s .)"
  removed="$(jq --argjson ours "$commands_json" \
    '[.. | objects | select(.command? as $c | $c != null and ($ours | index($c)))] | length' "$SETTINGS")"
  if [ "$removed" -gt 0 ]; then
    cp "$SETTINGS" "$SETTINGS.bak.$(date +%Y%m%d%H%M%S)"
    updated="$(jq --argjson ours "$commands_json" '
      .hooks |= with_entries(
        .value |= (map(.hooks |= map(select((.command // "") as $c | $ours | index($c) | not)))
          | map(select(.hooks | length > 0))))
      | .hooks |= with_entries(select(.value | length > 0))
      | if .hooks == {} then del(.hooks) else . end' "$SETTINGS")"
    printf '%s\n' "$updated" > "$SETTINGS"
  fi
fi
changes=$((changes + removed))
ok "$removed removed"

step 3 Upstream
# Only skills the lock file records as installed from that repository, so a copy from elsewhere stays.
dropped=0
if [ -f "$UPSTREAM" ] && [ -f "$SKILL_LOCK" ]; then
  while read -r repo skill _; do
    case "$repo" in "" | "#"*) continue ;; esac
    jq -e --arg skill "$skill" --arg repo "$repo" '.skills[$skill].source == $repo' "$SKILL_LOCK" > /dev/null || continue
    rm -rf "${CLAUDE_DIR:?}/skills/$skill"
    updated="$(jq --arg skill "$skill" 'del(.skills[$skill])' "$SKILL_LOCK")"
    printf '%s\n' "$updated" > "$SKILL_LOCK"
    dropped=$((dropped + 1))
  done < <(tr -d '\r' < "$UPSTREAM")
fi
# Skills installed by their own CLI, listed by install.sh: also drop their subagents and hooks.
if [ -f "$CLI_SKILLS" ]; then
  while IFS= read -r skill; do
    [ -n "$skill" ] || continue
    rm -rf "${CLAUDE_DIR:?}/skills/$skill"
    rm -f "$CLAUDE_DIR/agents/$skill"-*.md
    if [ -f "$SETTINGS" ]; then
      updated="$(jq --arg script "skills/$skill/scripts/" '
        if .hooks then
          .hooks |= with_entries(
            .value |= (map(.hooks |= map(select((.command // "") | gsub("\\\\"; "/") | contains($script) | not)))
              | map(select(.hooks | length > 0))))
          | .hooks |= with_entries(select(.value | length > 0))
          | if .hooks == {} then del(.hooks) else . end
        else . end
        | if (.description? // "") | startswith("Impeccable design detector") then del(.description) else . end' "$SETTINGS")"
      if [ "$updated" != "$(jq . "$SETTINGS")" ]; then
        [ "$removed" -gt 0 ] || cp "$SETTINGS" "$SETTINGS.bak.$(date +%Y%m%d%H%M%S)"
        printf '%s\n' "$updated" > "$SETTINGS"
      fi
    fi
    dropped=$((dropped + 1))
  done < "$CLI_SKILLS"
  rm "$CLI_SKILLS"
fi
rm -f "$CLAUDE_DIR"/.gh44-upstream.*
changes=$((changes + dropped))
ok "$dropped removed"

step 4 Repo
if [ "$remove_repo" = true ]; then
  rm -rf "$BRAIN"
  ok "deleted $BRAIN"
  changes=$((changes + 1))
else
  ok "kept $BRAIN (pass $REMOVE_REPO_FLAG to delete it)"
fi

if [ "$changes" -eq 0 ]; then
  printf '\n%sNothing to remove.%s\n\n' "$bold" "$reset"
else
  printf '\n%sDone.%s Open a new Claude Code session to drop it.\n\n' "$bold" "$reset"
fi
