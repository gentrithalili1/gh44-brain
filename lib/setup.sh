# Sourced by install.sh, uninstall.sh and lib/check.sh. Expects BRAIN to be set.
CLAUDE_DIR="$HOME/.claude"
SETTINGS="$CLAUDE_DIR/settings.json"
UPSTREAM="$BRAIN/upstream-skills.txt"
SKILL_LOCK="$HOME/.agents/.skill-lock.json"
# Lists the cli skills install.sh installed, so copies the user installed are left alone.
CLI_SKILLS="$CLAUDE_DIR/.gh44-brain-cli-skills"
# What the user picked: {"options": {"<id>": true|false}, "learning": "push"|"local"}. hooks/update-upstream.sh reads it too.
CHOICES="$CLAUDE_DIR/.gh44-brain.json"
# "<event> <script> <matcher, - for none> [option that turns it off]"
HOOKS=(
  "SessionStart budget-check.sh -"
  "SessionStart update-upstream.sh -"
  "UserPromptSubmit capture-corrections.sh -"
  "UserPromptSubmit mark-turn.sh -"
  "PostToolUse check-code.sh Edit|Write|MultiEdit lint"
  "Stop check-changed.sh - lint"
)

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

# saved_choice FILTER [ID]: a value from the choices file, "null" when it is not saved.
saved_choice() {
  [ -f "$CHOICES" ] || { echo null; return; }
  jq -r --arg id "${2:-}" "$1 | tostring" "$CHOICES" | tr -d '\r'
}
# is_on ID: the user's choice, else the default: on.
is_on() {
  [ "$(saved_choice '.options[$id]' "$1")" != false ]
}
# list_optional: "<skill> <description>" for each optional skill in upstream-skills.txt.
list_optional() {
  [ -f "$UPSTREAM" ] || return 0
  tr -d '\r' < "$UPSTREAM" | while read -r repo skill _ optional text; do
    case "$repo" in "" | "#"*) continue ;; esac
    [ "$optional" != optional ] || echo "$skill $text"
  done
}
# list_off: the optional skills the user turned off.
list_off() {
  local skill
  while read -r skill _; do
    is_on "$skill" || echo "$skill"
  done < <(list_optional)
}

# Backs up settings.json once per run, before the first change to it.
settings_saved=false
backup_settings() {
  [ "$settings_saved" = false ] && [ -f "$SETTINGS" ] || return 0
  cp "$SETTINGS" "$SETTINGS.bak.$(date +%Y%m%d%H%M%S)"
  settings_saved=true
}

# remove_upstream REPO SKILL: only when the lock file records it from that repository, so a copy from elsewhere stays.
remove_upstream() {
  local updated
  [ -f "$SKILL_LOCK" ] || return 1
  jq -e --arg skill "$2" --arg repo "$1" '.skills[$skill].source == $repo' "$SKILL_LOCK" > /dev/null || return 1
  rm -rf "${CLAUDE_DIR:?}/skills/$2"
  updated="$(jq --arg skill "$2" 'del(.skills[$skill])' "$SKILL_LOCK")"
  printf '%s\n' "$updated" > "$SKILL_LOCK"
}

# remove_cli_skill SKILL: only when install.sh installed it; also drops its subagents and hooks.
remove_cli_skill() {
  local updated rest
  [ -f "$CLI_SKILLS" ] && grep -Fxq -- "$1" "$CLI_SKILLS" || return 1
  rm -rf "${CLAUDE_DIR:?}/skills/$1"
  rm -f "$CLAUDE_DIR/agents/$1"-*.md
  if [ -f "$SETTINGS" ]; then
    updated="$(jq --arg script "skills/$1/scripts/" '
      if .hooks then
        .hooks |= with_entries(
          .value |= (map(.hooks |= map(select((.command // "") | gsub("\\\\"; "/") | contains($script) | not)))
            | map(select(.hooks | length > 0))))
        | .hooks |= with_entries(select(.value | length > 0))
        | if .hooks == {} then del(.hooks) else . end
      else . end
      | if (.description? // "") | startswith("Impeccable design detector") then del(.description) else . end' "$SETTINGS")"
    if [ "$updated" != "$(jq . "$SETTINGS")" ]; then
      backup_settings
      printf '%s\n' "$updated" > "$SETTINGS"
    fi
  fi
  rest="$(grep -Fxv -- "$1" "$CLI_SKILLS" || true)"
  if [ -n "$rest" ]; then printf '%s\n' "$rest" > "$CLI_SKILLS"; else rm "$CLI_SKILLS"; fi
}
