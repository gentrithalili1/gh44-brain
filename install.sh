#!/usr/bin/env bash
# Installs gh44-brain: links it into ~/.claude and registers its hooks. Safe to run again.
# In a terminal it asks what to install and remembers the answers in ~/.claude/.gh44-brain.json.
#   --yes           ask nothing: use the saved answers, else the defaults
#   --reconfigure   ask everything again
#   --check         only check that the install works
set -euo pipefail

BRAIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$BRAIN/lib/setup.sh"
SKILLS_CLI="skills@1.7.2"
IMPECCABLE_CLI="impeccable@4.13.20"
STEPS=7
changes=0

usage() { echo "usage: install.sh [--yes | --reconfigure | --check]" >&2; exit 1; }
[ "$#" -le 1 ] || usage
reconfigure=false interactive=false
if [ -t 0 ] && [ -t 1 ]; then interactive=true; fi
case "${1:-}" in
  "") ;;
  --yes) interactive=false ;;
  --reconfigure)
    reconfigure=true
    [ "$interactive" = true ] || { echo "install: --reconfigure needs a terminal" >&2; exit 1; }
    ;;
  --check) exec "$BRAIN/lib/check.sh" ;;
  *) usage ;;
esac

# Git Bash copies on `ln -s` by default; ask for real Windows symlinks so the brain stays linked.
[ "$windows" = false ] || export MSYS=winsymlinks:nativestrict CYGWIN=winsymlinks:nativestrict
# hook_command SCRIPT: the settings.json command for a hook, a C:/ path on Windows.
hook_command() {
  if [ "$windows" = true ]; then
    printf '%q' "$(cygpath -m "$BRAIN/hooks/$1")"
  else
    printf '%q' "$BRAIN/hooks/$1"
  fi
}
# Without Developer Mode or admin, Windows blocks symlinks: folders get junctions and files hard links instead.
# Hard links look like real files, so they are listed here for later runs and uninstall.sh.
HARDLINKS="$CLAUDE_DIR/.gh44-brain-hardlinks"
is_hardlink() { [ "$windows" = true ] && [ -f "$HARDLINKS" ] && grep -Fxq -- "$1" "$HARDLINKS"; }
# linked_to TARGET SOURCE: TARGET already points at SOURCE.
linked_to() {
  if [ -L "$1" ]; then
    [ "$(readlink "$1")" = "$2" ]
  else
    is_hardlink "$1" && [ "$symlinks" = false ] && [ "$1" -ef "$2" ]
  fi
}
# is_brain_copy FILE SOURCE: FILE holds a version of SOURCE that git knows, so removing it loses nothing.
is_brain_copy() {
  local rel="${2#"$BRAIN/"}" blob
  [ "$1" -ef "$2" ] && return
  blob="$(git -C "$BRAIN" hash-object --path "$rel" -- "$1" 2> /dev/null)" || return 1
  grep -q " $blob " < <(git -C "$BRAIN" log --all --format= --raw --no-abbrev -- "$rel" 2> /dev/null)
}
# drop_hardlink FILE SOURCE: remove a listed hard link; local edits git does not know are kept as FILE.bak.
drop_hardlink() {
  if is_brain_copy "$1" "$2"; then
    rm -f "$1"
  else
    mv -f "$1" "$1.bak"
    echo "install: $1 had local edits, kept as $1.bak" >&2
  fi
}

if [ -t 1 ]; then
  bold=$'\033[1m' dim=$'\033[2m' green=$'\033[32m' red=$'\033[31m' reset=$'\033[0m'
else
  bold="" dim="" green="" red="" reset=""
fi
step() { printf '%s[%s/%s]%s %-8s ' "$dim" "$1" "$STEPS" "$reset" "$2"; }
ok() { printf '%s✓%s %s\n' "$green" "$reset" "$1"; }
failed() { printf '%s✗%s %s\n' "$red" "$reset" "$1"; }
# busy TEXT: a spinner after the step name until idle, only in a terminal.
spinner=""
busy() {
  idle
  [ -t 1 ] || return 0
  printf '\0337'
  (
    trap - EXIT
    # Stops by itself when the installer is gone.
    while kill -0 "$$" 2> /dev/null; do
      for frame in ⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏; do
        printf '\0338\033[K%s %s%s%s' "$frame" "$dim" "$1" "$reset"
        sleep 0.1
      done
    done
  ) &
  spinner=$!
}
idle() {
  [ -n "$spinner" ] || return 0
  kill "$spinner" 2> /dev/null || true
  wait "$spinner" 2> /dev/null || true
  spinner=""
  printf '\0338\033[K'
}
trap idle EXIT
changed() { [ "$1" -gt 0 ] && printf ' (%s changed)' "$1" || true; }

printf '\n%sgh44-brain%s %s· a personal agent brain%s\n' "$bold" "$reset" "$dim" "$reset"
printf 'One brain for every Claude Code session: rules, workflow skills, lint and learning.\n\n'

step 1 Tools
missing=()
for tool in jq; do
  # type -P skips the jq() wrapper, so only a real jq on PATH counts.
  type -P "$tool" > /dev/null || missing+=("$tool")
done
if [ "${#missing[@]}" -eq 0 ]; then
  ok "jq"
elif [ "$windows" = true ]; then
  if ! command -v winget > /dev/null; then
    failed "missing ${missing[*]}"
    echo "install: missing ${missing[*]} and winget. Install jq (https://jqlang.org/download) and run this again." >&2
    exit 1
  fi
  busy "installing jq"
  winget install --exact --id jqlang.jq --silent --accept-source-agreements --accept-package-agreements > /dev/null 2>&1 || true
  idle
  # winget puts jq on the user PATH for new terminals; add that PATH for this run too.
  user_path="$(powershell.exe -NoProfile -Command '[Environment]::GetEnvironmentVariable("Path", "User")' | tr -d '\r')"
  PATH="$PATH:$(cygpath -p "$user_path")"
  if ! type -P jq > /dev/null; then
    failed "could not install ${missing[*]}"
    echo "install: \`winget install jqlang.jq\` failed. Install jq yourself, open a new terminal and run this again." >&2
    exit 1
  fi
  ok "installed ${missing[*]}"
  changes=$((changes + 1))
elif ! command -v brew > /dev/null; then
  failed "missing ${missing[*]}"
  echo "install: missing ${missing[*]}. Install Homebrew (https://brew.sh) and run this again, or install them yourself." >&2
  exit 1
else
  busy "installing ${missing[*]}"
  brew install "${missing[@]}" > /dev/null
  idle
  ok "installed ${missing[*]}"
  changes=$((changes + 1))
fi

# A CLAUDE.md of the user's own stays; the brain then adds only its rules, skills and agents.
keep_claude=false
if [ -e "$CLAUDE_DIR/CLAUDE.md" ] && ! [ "$CLAUDE_DIR/CLAUDE.md" -ef "$BRAIN/CLAUDE.md" ] && ! is_hardlink "$CLAUDE_DIR/CLAUDE.md"; then
  keep_claude=true
fi

# confirm QUESTION: yes on enter.
confirm() {
  local answer
  printf '%s [Y/n] ' "$1"
  read -r answer || return 1
  case "$answer" in "" | [Yy]*) return 0 ;; esac
  return 1
}
# offer_tool COMMAND BREW_NAME WINGET_ID WHY
offer_tool() {
  type -P "$1" > /dev/null && return
  if [ "$windows" = true ] && command -v winget > /dev/null; then
    confirm "$1 is missing: $4. Install it with winget?" || return 0
    winget install --exact --id "$3" --accept-source-agreements --accept-package-agreements || true
    echo "Open a new terminal and run this again if $1 is still not found."
  elif command -v brew > /dev/null; then
    confirm "$1 is missing: $4. Install it with Homebrew?" || return 0
    brew install "$2" || echo "install: could not install $1" >&2
  else
    echo "$1 is missing: $4. Install it yourself, then run this again."
  fi
  hash -r
}

# menu MODE: arrows move, enter confirms. Reads menu_items, sets menu_at to the row the cursor is on.
# MODE many: space switches a row on or off in menu_on. MODE one: the row under the cursor is the answer.
menu() {
  local mode="$1" count="${#menu_items[@]}" key rest i width mark line pointer tty_state first=true
  width="$(stty size 2> /dev/null | cut -d ' ' -f 2)"
  [ "${width:-0}" -gt 20 ] || width=80
  menu_at=0
  tty_state="$(stty -g)"
  # Raw keys for the whole menu, so fast typing is neither lost nor shown.
  trap 'stty "$tty_state"; printf "\033[?25h\n"; exit 130' INT TERM
  stty -echo -icanon min 1 time 0
  printf '\033[?25l'
  while :; do
    [ "$first" = true ] || printf '\033[%sA' "$count"
    first=false
    for i in "${!menu_items[@]}"; do
      mark=""
      if [ "$mode" = many ]; then
        if [ "${menu_on[$i]}" = true ]; then mark="${green}◉${reset} "; else mark="◯ "; fi
      fi
      pointer=" "
      [ "$i" -ne "$menu_at" ] || pointer="❯"
      # A line that wraps would break the redraw.
      line="${menu_items[$i]}"
      line="${line:0:$((width - 7))}"
      [ "$i" -ne "$menu_at" ] || line="$bold$line$reset"
      printf '\r\033[2K  %s %s%s\n' "$pointer" "$mark" "$line"
    done
    if ! IFS= read -r -n 1 key; then
      stty "$tty_state"
      printf '\033[?25h'
      exit 1
    fi
    case "$key" in
      "") break ;;
      " ")
        [ "$mode" = many ] || continue
        if [ "${menu_on[$menu_at]}" = true ]; then menu_on[$menu_at]=false; else menu_on[$menu_at]=true; fi
        ;;
      k) menu_at=$(((menu_at + count - 1) % count)) ;;
      j) menu_at=$(((menu_at + 1) % count)) ;;
      $'\033')
        # An arrow key is escape plus two more characters.
        rest=""
        IFS= read -r -n 2 -t 1 rest || true
        case "$rest" in
          "[A" | OA) menu_at=$(((menu_at + count - 1) % count)) ;;
          "[B" | OB) menu_at=$(((menu_at + 1) % count)) ;;
        esac
        ;;
    esac
  done
  stty "$tty_state"
  printf '\033[?25h'
  trap - INT TERM
}

# pick_options: the user switches the optional parts on or off in option_on.
pick_options() {
  local i
  printf '\n%sWhich extras do you want?%s All recommended. The workflow skills are always installed.\n' "$bold" "$reset"
  printf '%s↑↓ move · space on/off · enter continue%s\n\n' "$dim" "$reset"
  menu_items=() menu_on=("${option_on[@]}")
  for i in "${!option_ids[@]}"; do
    menu_items+=("$(printf '%-31s %s' "${option_ids[$i]}" "${option_texts[$i]}")")
  done
  menu many
  option_on=("${menu_on[@]}")
}

# is_picked ID: on in the menu, which is not saved yet.
is_picked() {
  local i
  for i in "${!option_ids[@]}"; do
    [ "${option_ids[$i]}" != "$1" ] || [ "${option_on[$i]}" = false ] || return 0
  done
  return 1
}

origin_url() { git -C "$BRAIN" remote get-url origin 2> /dev/null || true; }
# A dry run asks the server for push access and sends nothing.
can_push() {
  GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="ssh -o BatchMode=yes" \
    git -C "$BRAIN" push --dry-run origin HEAD:refs/heads/gh44-push-check > /dev/null 2>&1
}
# pick_learning: sets learning to push, fork or local.
pick_learning() {
  learning=push
  if can_push; then return; fi
  printf '\n%sWhere should learned rules go?%s /gh44-learn commits them in this folder, and you cannot push to %s.\n' \
    "$bold" "$reset" "$(origin_url | grep . || echo "a remote")"
  printf '%s↑↓ move · enter pick%s\n\n' "$dim" "$reset"
  menu_items=(
    "Your own GitHub fork: rules are pushed, and shared between your machines"
    "Only this machine: commits are never pushed"
  )
  menu one
  if [ "$menu_at" -eq 0 ]; then learning=fork; else learning=local; fi
}
fork_brain() {
  local branch
  (cd "$BRAIN" && gh repo fork --remote) || return 1
  # gh renames the old origin to upstream, and the branch follows it: point the branch at the fork.
  branch="$(git -C "$BRAIN" symbolic-ref --short HEAD)" || return 1
  git -C "$BRAIN" config "branch.$branch.remote" origin
  git -C "$BRAIN" config "branch.$branch.merge" "refs/heads/$branch"
  git -C "$BRAIN" fetch -q origin
  can_push
}

owner_line="- I'm Gentrit, a senior frontend engineer working mostly in React and TypeScript"
# CLAUDE.md introduces Gentrit until someone else says who they are.
needs_introduction() {
  [ "$keep_claude" = false ] && grep -qxF -- "$owner_line" "$BRAIN/CLAUDE.md" || return 1
  case "$learning" in fork | local) return 0 ;; esac
  ! origin_url | grep -q '[:/]gentrithalili1/'
}

learning="$(saved_choice .learning)"
who=""
if [ "$interactive" = true ]; then
  option_ids=() option_texts=() option_on=()
  while read -r id text; do
    option_ids+=("$id") option_texts+=("$text")
  done < <(
    list_optional
    echo "lint Check TypeScript edits with ESLint"
  )
  ask_options="$reconfigure"
  for id in "${option_ids[@]}"; do
    [ "$(saved_choice '.options[$id]' "$id")" != null ] || ask_options=true
    if is_on "$id"; then option_on+=(true); else option_on+=(false); fi
  done
  ask_learning=false
  if [ "$reconfigure" = true ] || [ "$learning" = null ]; then ask_learning=true; fi

  [ "$ask_options" = false ] || pick_options
  [ "$ask_learning" = false ] || pick_learning
  if needs_introduction; then
    printf '\nWho are you? One line for CLAUDE.md, for example "I'"'"'m Ana, a backend engineer working in Go": '
    read -r who || true
  fi

  printf '\n'
  offer_tool npx node OpenJS.NodeJS.LTS "it installs the skills and runs the lint"
  if [ -f "$BRAIN/lint/package.json" ] && is_picked lint; then
    offer_tool pnpm pnpm pnpm.pnpm "it installs the lint packages"
  fi
  offer_tool gh gh GitHub.cli "the PR and review skills use it"
  if type -P gh > /dev/null && ! gh auth token > /dev/null 2>&1 && confirm "gh is not logged in. Log in to GitHub now?"; then
    gh auth login || true
  fi

  if [ "$ask_options" = true ] || [ "$ask_learning" = true ]; then
    printf '%sReady to install%s into %s\n' "$bold" "$reset" "$CLAUDE_DIR"
    for i in "${!option_ids[@]}"; do
      if [ "${option_on[$i]}" = true ]; then printf '  + %s\n' "${option_ids[$i]}"; else printf '  - %s (off)\n' "${option_ids[$i]}"; fi
    done
    case "$learning" in
      fork) echo "  Learned rules: pushed to a new fork on your GitHub account" ;;
      local) echo "  Learned rules: only on this machine" ;;
      *) echo "  Learned rules: pushed to $(origin_url)" ;;
    esac
    [ "$keep_claude" = false ] || echo "  Your own CLAUDE.md stays as it is"
    if ! confirm "Go?"; then
      echo "Nothing installed."
      exit 0
    fi
    if [ "$learning" = fork ] && ! fork_brain; then
      echo "install: could not set up a fork, so learned rules stay on this machine. Try again with install.sh --reconfigure" >&2
      learning=local
    fi
    [ "$learning" != fork ] || learning=push
    mkdir -p "$CLAUDE_DIR"
    choices="$(for i in "${!option_ids[@]}"; do printf '%s %s\n' "${option_ids[$i]}" "${option_on[$i]}"; done \
      | jq -R 'split(" ") | {(.[0]): (.[1] == "true")}' | jq -s --arg learning "$learning" '{options: add, learning: $learning}')"
    if [ "$choices" != "$(cat "$CHOICES" 2> /dev/null)" ]; then
      printf '%s\n' "$choices" > "$CHOICES"
      changes=$((changes + 1))
    fi
  fi
  if [ -n "$who" ]; then
    # ENVIRON, not -v: awk -v would read backslashes in the answer as escapes.
    old="$owner_line" new="- $who" awk '$0 == ENVIRON["old"] { print ENVIRON["new"]; next } { print }' "$BRAIN/CLAUDE.md" > "$BRAIN/CLAUDE.md.tmp"
    cat "$BRAIN/CLAUDE.md.tmp" > "$BRAIN/CLAUDE.md" && rm "$BRAIN/CLAUDE.md.tmp"
    changes=$((changes + 1))
  fi
  printf '\n'
elif needs_introduction; then
  echo "install: CLAUDE.md still introduces Gentrit; put yourself in its \"Who am I\" line" >&2
fi
off=()
while IFS= read -r skill; do
  off+=("$skill")
done < <(list_off)
# is_off SKILL: the user turned this optional skill off.
is_off() {
  local skill
  for skill in ${off[@]+"${off[@]}"}; do
    [ "$skill" != "$1" ] || return 0
  done
  return 1
}

step 2 Lint
if is_on lint && [ "$windows" = true ] && [ -f "$BRAIN/lint/package.json" ] && [ ! -d "$BRAIN/lint/node_modules" ] \
  && ! command -v pnpm > /dev/null && command -v npm > /dev/null; then
  npm install --global pnpm > /dev/null 2>&1 || true
  hash -r
fi
if ! is_on lint; then
  ok "off"
elif [ ! -f "$BRAIN/lint/package.json" ]; then
  ok "nothing to install"
elif [ -d "$BRAIN/lint/node_modules" ]; then
  ok "packages ready"
elif command -v pnpm > /dev/null; then
  busy "installing the lint packages"
  pnpm install --dir "$BRAIN/lint" --frozen-lockfile > /dev/null
  idle
  ok "packages installed"
  changes=$((changes + 1))
else
  failed "skipped, pnpm is missing"
  echo "install: pnpm is missing, so ESLint checks are skipped (install Node and pnpm, then run this again)" >&2
fi

step 3 Links
# .gitattributes only applies on checkout: rewrite files an older CRLF checkout left, so hook shebangs run.
crlf=()
while IFS= read -r file; do
  crlf+=("$file")
done < <(git -C "$BRAIN" ls-files --eol 2> /dev/null | awk -F '\t' '$1 ~ /^i\/lf +w\/crlf/ { print $2 }')
if [ "${#crlf[@]}" -gt 0 ]; then
  if (cd "$BRAIN" && git diff --quiet -- "${crlf[@]}" && rm -- "${crlf[@]}" && git checkout -- "${crlf[@]}"); then
    changes=$((changes + ${#crlf[@]}))
  else
    echo "install: ${#crlf[@]} brain files have CRLF line endings and local changes; commit them, then run \`git rm --cached -r -q . && git reset --hard\` in $BRAIN" >&2
  fi
fi

# The brain owns one link in ~/.claude/rules, named gh44. Other files there belong to other tools and are never touched.
sources=("$BRAIN/rules")
targets=("$CLAUDE_DIR/rules/gh44")
if [ "$keep_claude" = false ]; then
  sources+=("$BRAIN/CLAUDE.md")
  targets+=("$CLAUDE_DIR/CLAUDE.md")
fi
base_count="${#targets[@]}"
unwanted=()
for skill in "$BRAIN"/skills/*/*/; do
  [ -d "$skill" ] || continue
  skill="${skill%/}"
  # A gh44-<skill> wrapper is no use without the upstream skill it wraps.
  name="$(basename "$skill")"
  if is_off "${name#gh44-}"; then
    unwanted+=("$CLAUDE_DIR/skills/$name")
    continue
  fi
  sources+=("$skill")
  targets+=("$CLAUDE_DIR/skills/$(basename "$skill")")
done
skill_count=$((${#targets[@]} - base_count))
for agent in "$BRAIN"/agents/*.md; do
  [ -f "$agent" ] || continue
  sources+=("$agent")
  targets+=("$CLAUDE_DIR/agents/$(basename "$agent")")
done

# Windows only creates symlinks with Developer Mode on (or as admin); otherwise fall back to junctions and hard links.
symlinks=true
if [ "$windows" = true ]; then
  probe="$(mktemp -d)"
  { ln -s "$BRAIN" "$probe/link" 2> /dev/null && [ -L "$probe/link" ]; } || symlinks=false
  rm -rf "$probe"
fi

# Older installs linked ~/.claude/rules itself, or one link per rule file. Those links are ours and are replaced below.
legacy_rules=false
if linked_to "$CLAUDE_DIR/rules" "$BRAIN/rules"; then legacy_rules=true; fi

# Check every target before linking anything, so a conflict never leaves a half install.
# A link whose target no longer exists (the brain moved) is replaced.
conflicts=()
for i in "${!targets[@]}"; do
  source="${sources[$i]}" target="${targets[$i]}"
  linked_to "$target" "$source" && continue
  if [ -L "$target" ]; then
    [ -e "$target" ] || continue
    conflicts+=("install: $target links to $(readlink "$target"), expected $source")
  elif [ -e "$target" ]; then
    # A hard link from an earlier run that git replaced (pull, checkout) is linked again.
    is_hardlink "$target" && continue
    conflicts+=("install: $target is a real file or folder; move it away first")
  fi
done
if [ "${#conflicts[@]}" -gt 0 ]; then
  failed "${#conflicts[@]} in the way"
  printf '%s\n' "${conflicts[@]}" >&2
  exit 1
fi

make_link() {
  if [ "$symlinks" = true ]; then
    ln -s "$1" "$2"
  elif [ -d "$1" ]; then
    "$(cygpath "${COMSPEC:-C:\Windows\System32\cmd.exe}")" //c mklink //J "$(cygpath -w "$2")" "$(cygpath -w "$1")" > /dev/null
  else
    ln "$1" "$2"
    # List it at once, so a later failure never leaves an unlisted hard link.
    printf '%s\n' "$2" >> "$HARDLINKS"
  fi
}

linked=0
if [ "$legacy_rules" = true ]; then
  rm "$CLAUDE_DIR/rules"
  linked=$((linked + 1))
fi
# Remove the old per-file rule links (any link that points into the brain's rules folder).
for link in "$CLAUDE_DIR"/rules/*; do
  [ -L "$link" ] || continue
  case "$(readlink "$link")" in
    "$BRAIN"/rules/*) rm "$link" && linked=$((linked + 1)) ;;
  esac
done
mkdir -p "$CLAUDE_DIR/rules" "$CLAUDE_DIR/skills" "$CLAUDE_DIR/agents"
for i in "${!targets[@]}"; do
  source="${sources[$i]}" target="${targets[$i]}"
  linked_to "$target" "$source" && continue
  if [ -L "$target" ]; then
    rm -f "$target"
  elif is_hardlink "$target"; then
    drop_hardlink "$target" "$source"
  fi
  make_link "$source" "$target"
  linked=$((linked + 1))
done
for link in ${unwanted[@]+"${unwanted[@]}"}; do
  [ -L "$link" ] || continue
  case "$(readlink "$link")" in
    "$BRAIN"/skills/*) rm "$link" && linked=$((linked + 1)) ;;
  esac
done
for link in "$CLAUDE_DIR"/skills/* "$CLAUDE_DIR"/agents/*; do
  [ -L "$link" ] && [ ! -e "$link" ] || continue
  case "$(readlink "$link")" in
    "$BRAIN"/skills/* | "$BRAIN"/agents/*) rm "$link" && linked=$((linked + 1)) ;;
  esac
done
hardlinked=()
if [ "$windows" = true ]; then
  # Drop hard links whose source left the brain, then list the hard links in place now.
  if [ -f "$HARDLINKS" ]; then
    while IFS= read -r old; do
      printf '%s\n' "${targets[@]}" | grep -Fxq -- "$old" && continue
      if [ -f "$old" ] && [ ! -L "$old" ]; then
        drop_hardlink "$old" "$BRAIN/${old#"$CLAUDE_DIR/"}"
        linked=$((linked + 1))
      fi
    done < "$HARDLINKS"
  fi
  for i in "${!targets[@]}"; do
    target="${targets[$i]}"
    if [ ! -L "$target" ] && [ -f "$target" ] && [ "$target" -ef "${sources[$i]}" ]; then
      hardlinked+=("$target")
    fi
  done
  if [ "${#hardlinked[@]}" -gt 0 ]; then
    printf '%s\n' "${hardlinked[@]}" > "$HARDLINKS"
  else
    rm -f "$HARDLINKS"
  fi
fi
changes=$((changes + linked))
claude_note="CLAUDE.md, "
[ "$keep_claude" = false ] || claude_note="kept your own CLAUDE.md, "
ok "${claude_note}rules, $skill_count skills, $((${#targets[@]} - base_count - skill_count)) agents$(changed "$linked")"
if [ "${#hardlinked[@]}" -gt 0 ]; then
  echo "install: Windows blocked symlinks, so files are hard links. Run this again after git pull, or turn on Developer Mode (Settings > System > For developers) and run it again." >&2
fi

# install_upstream REPO SKILL MODE
install_upstream() {
  if [ "$3" != cli ]; then
    npx -y "$SKILLS_CLI" add "$1" -g -a claude-code --copy -y -s "$2" > /dev/null 2>&1
    return
  fi
  [ "$2" = impeccable ] || return 1
  # Its installer adds hooks to settings.json.
  backup_settings
  npx -y "$IMPECCABLE_CLI" install -y --providers=claude --scope=global < /dev/null > /dev/null 2>&1 || return 1
  [ -e "$CLAUDE_DIR/skills/$2" ] || return 1
  grep -Fxq -- "$2" "$CLI_SKILLS" 2> /dev/null || printf '%s\n' "$2" >> "$CLI_SKILLS"
}

step 4 Upstream
upstream_total=0
missing_upstream=()
if [ -f "$UPSTREAM" ]; then
  while read -r repo skill mode _; do
    case "$repo" in "" | "#"*) continue ;; esac
    if is_off "$skill"; then
      if [ "$mode" = cli ]; then remove_cli_skill "$skill"; else remove_upstream "$repo" "$skill"; fi && changes=$((changes + 1))
      continue
    fi
    upstream_total=$((upstream_total + 1))
    [ -e "$CLAUDE_DIR/skills/$skill" ] || missing_upstream+=("$repo $skill $mode")
  # Strip CR, so a CRLF checkout of the list still reads clean names.
  done < <(tr -d '\r' < "$UPSTREAM")
fi
if [ "${#missing_upstream[@]}" -eq 0 ]; then
  ok "$upstream_total skills"
elif ! command -v npx > /dev/null; then
  failed "skipped, npx is missing"
  echo "install: npx is missing, so the skills in upstream-skills.txt are not installed (install Node, then run this again)" >&2
else
  installed=0 not_installed=0 errors=""
  for entry in "${missing_upstream[@]}"; do
    read -r repo skill mode <<< "$entry"
    busy "$((installed + not_installed + 1))/${#missing_upstream[@]} $skill"
    if install_upstream "$repo" "$skill" "$mode"; then
      installed=$((installed + 1))
    else
      not_installed=$((not_installed + 1))
      errors="${errors}install: could not install $skill from $repo (check the network, then run this again)"$'\n'
    fi
  done
  idle
  changes=$((changes + installed))
  if [ "$not_installed" -gt 0 ]; then
    failed "$not_installed of $upstream_total skills not installed"
  else
    ok "$upstream_total skills$(changed "$installed")"
  fi
  printf '%s' "$errors" >&2
fi
changes=$((changes + $("$BRAIN/hooks/update-upstream.sh" --apply-manual)))

step 5 Hooks
# inbox.md is gitignored, so a fresh clone needs one for capture-corrections to write to.
if [ ! -f "$BRAIN/inbox.md" ]; then
  printf '# Inbox\n\nPaste raw rules, notes and links below the marker. Run `/gh44-learn review` to go through them.\n\n<!-- items below -->\n' > "$BRAIN/inbox.md"
  changes=$((changes + 1))
fi
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"
added=0
add_hook() {
  local event="$1" script="$2" matcher="${3:-}" command updated
  command="$(hook_command "$script")"
  if jq -e --arg command "$command" '[.. | objects | select(.command? == $command)] | length > 0' "$SETTINGS" > /dev/null; then
    return
  fi
  backup_settings
  # Drop this hook's entry from an earlier brain location before adding the current one.
  updated="$(jq --arg event "$event" --arg command "$command" --arg suffix "/hooks/$script" --arg matcher "$matcher" '
    .hooks[$event] = (
      ((.hooks[$event] // [])
        | map(.hooks |= map(select((.command // "") | endswith($suffix) | not)))
        | map(select(.hooks | length > 0)))
      + [(if $matcher == "" then {} else {matcher: $matcher} end) + {hooks: [{type: "command", command: $command}]}])' "$SETTINGS")"
  printf '%s\n' "$updated" > "$SETTINGS"
  added=$((added + 1))
}
# drop_hook SCRIPT: remove its entries, so settings never point at a hook that is off or deleted.
drop_hook() {
  local updated
  jq -e --arg suffix "/hooks/$1" '[.. | objects | select((.command? // "") | endswith($suffix))] | length > 0' "$SETTINGS" > /dev/null || return 0
  backup_settings
  updated="$(jq --arg suffix "/hooks/$1" '.hooks |= with_entries(.value |= (map(.hooks |= map(select((.command // "") | endswith($suffix) | not))) | map(select(.hooks | length > 0)))) | .hooks |= with_entries(select(.value | length > 0))' "$SETTINGS")"
  printf '%s\n' "$updated" > "$SETTINGS"
  added=$((added + 1))
}
hook_count=0
for hook in "${HOOKS[@]}"; do
  read -r event script matcher option <<< "$hook"
  if [ -n "$option" ] && ! is_on "$option"; then
    drop_hook "$script"
    continue
  fi
  add_hook "$event" "$script" "${matcher#-}"
  hook_count=$((hook_count + 1))
done
# Retired hooks.
for script in load-structure.sh worktree-keyword.sh herdr-sync.sh; do
  drop_hook "$script"
done
changes=$((changes + added))
ok "$hook_count hooks$(changed "$added")"

step 6 Guards
guarded=0
# Rules an earlier version added and this one no longer has.
if [ -f "$PERMISSIONS_ADDED" ]; then
  while IFS= read -r rule; do
    printf '%s\n' "${PERMISSIONS[@]}" | grep -Fxq -- "$rule" && continue
    remove_permission "$rule"
    guarded=$((guarded + 1))
  done < "$PERMISSIONS_ADDED"
  kept="$(printf '%s\n' "${PERMISSIONS[@]}" | grep -Fx -f "$PERMISSIONS_ADDED" || true)"
  printf '%s\n' "$kept" | sed '/^$/d' > "$PERMISSIONS_ADDED"
fi
for rule in "${PERMISSIONS[@]}"; do
  has_permission "$rule" && continue
  backup_settings
  updated="$(jq --arg list "${rule%% *}" --arg rule "${rule#* }" '.permissions[$list] = (.permissions[$list] // []) + [$rule]' "$SETTINGS")"
  printf '%s\n' "$updated" > "$SETTINGS"
  grep -Fxq -- "$rule" "$PERMISSIONS_ADDED" 2> /dev/null || printf '%s\n' "$rule" >> "$PERMISSIONS_ADDED"
  guarded=$((guarded + 1))
done
changes=$((changes + guarded))
ok "${#PERMISSIONS[@]} permission rules$(changed "$guarded")"

step 7 Check
printf '\n'
healthy=true
"$BRAIN/lib/check.sh" || healthy=false

if [ "$healthy" = false ]; then
  printf '\n%sInstalled, but not everything works.%s Fix the lines with a cross above, then run install.sh --check\n\n' "$bold" "$reset"
elif [ "$changes" -eq 0 ]; then
  printf '\n%sUp to date.%s\n\n' "$bold" "$reset"
else
  printf '\n%sDone.%s Open a new Claude Code session, then try /gh44-plan.\n\n' "$bold" "$reset"
fi
