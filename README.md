<p align="center"><img src="docs/banner.png" alt="gh44-brain: claude code, my way"></p>

# gh44-brain

**A personal agent brain for Claude Code.**

Clone it once and every Claude Code session, in any repository, works the same; same rules, same workflow, same code conventions. Lint hooks check the code for free, and it learns from the corrections.

```bash
git clone git@github.com:gentrithalili1/gh44-brain.git && gh44-brain/install.sh
```

> On a conflict, the repository's own `CLAUDE.md` / `AGENTS.md`, rules and skills win. gh44-brain fills the gaps.

**Use it yourself:** clone it and run `install.sh`. It asks which optional parts you want, who you are, and where learned rules go: your own fork, which it creates, or only this machine. A `CLAUDE.md` you already have stays as it is. The skills, agents and hooks work for anyone; the rules in `rules/` are Gentrit's, a starting point to keep, edit or delete. `/gh44-learn` commits there, so the brain adapts to you over time. Clear `log.md` to start your own history.

<br>
<br>

## How it works

```mermaid
flowchart LR
    I[install.sh] -->|links| C["~/.claude<br/>CLAUDE.md · rules · skills · agents"]
    I -->|installs| U[Matt's skills and Impeccable<br/>upstream-skills.txt]
    I -->|registers| H[hooks]
    C --> S((Claude Code session<br/>in any repo))
    U --> S
    H --> S
    S -->|correction| N[inbox.md]
    N -->|/gh44-learn review| R[new rule in gh44-brain]
    R -->|commit + push| C
```

| Part                                                | Lives in                             | Loaded                          |
| --------------------------------------------------- | ------------------------------------ | ------------------------------- |
| 🧭 **Rules**: how I work and how I write code       | `rules/`                             | Every session (under 160 lines); code rules only next to JS/TS files |
| 🧰 **Skills**: the workflow steps                   | `skills/` + [Matt's skills](#skills) | When used                       |
| 🤖 **Agents**: build, research, review and verify in the background | `agents/`              | When used                       |
| 🔍 **Lint + hooks**: conventions as ESLint rules | `lint/`, `hooks/`                    | Free, no tokens                 |
| 🧠 **Learning**: corrections become rules           | `/gh44-learn`                        | When learning                   |

Everything is linked, not copied: editing this repo changes every session at once.

<br>
<br>

## The workflow

```mermaid
flowchart LR
    A[1. Clarify] --> B[2. Plan] --> C[3. Implement] --> D[4. Decide] --> E[5. Ship]
    S([Small task]) -.-> C
```

```text
/gh44-clarify ABC-123   # optional: interview until nothing is open
/gh44-plan              # goal, approach, tasks → you approve
/gh44-implement         # builds, tests, verifies, reviews itself
                        # you decide the numbered judgement calls
/gh44-create-pr         # commit, push, open the PR
/gh44-address-review    # triage review comments + CI, you say "ship"
```

| Step             | You run                                 | What happens                                                                                                                                                                |
| ---------------- | --------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **1. Clarify**   | `/gh44-clarify [ticket]`                | Reads the ticket, then interviews you in rounds of numbered questions with a recommended answer each. Claude looks up the facts and asks you only for decisions.            |
| **2. Plan**      | `/gh44-plan [ticket]`                   | Goal, approach, where it is tested, and the tasks in build order: what each delivers, the units it touches, acceptance criteria. Over 6 tasks: suggests sub-tickets to create and how to continue. Ends when you approve.                            |
| **3. Implement** | `/gh44-implement [ticket] [--worktree] [--here] [--security] [--ui]` | `gh44-implementer` builds the plan in the background, each slice red → green (`tdd`) plus typecheck and tests, while you keep talking to Claude; changes you agree on are sent to it. Then `gh44-verifier` and the reviewer agents (bugs, standards, security with `--security` or on a high-risk change, UX and UI only with `--ui`, a challenge of the bugs and security findings): clear fixes applied, judgement calls listed for you. Never commits. `--here` builds in the session instead. |
| **4. Decide**    | Read implement's report                 | Pick the judgement calls to apply ("apply 1 and 3"). Optional: `/code-review` for a second bug hunt.                                                                               |
| **5. Ship**      | `/gh44-create-pr`                       | Verifies, commits, pushes, opens the PR. The body has a summary visual, before/after evidence and merge danger.                                                             |
| **6. Address**   | `/gh44-address-review [pr]`             | Triages unresolved threads, comments and failing CI into Fix / Push back / Question. Applies what you pick, verifies, leaves it uncommitted. On "ship": commits, pushes, replies go into a pending review. |

- **Small task** (a bug, one clear area): start at `/gh44-implement <ticket>`. It writes 2-4 acceptance criteria and asks open questions before building.
- **Open UI or state question**: between clarify and plan, `/gh44-prototype` builds throwaway variants on a `prototype/<name>` branch to settle it.
- **Clear ticket**: start at `/gh44-plan <ticket>`. It asks its open questions itself, in numbered rounds like `grilling`.
- **Clarify, plan and implement run in one session**, so each builds on the last. Clarify decides _what_, plan decides _how_.
- **Research runs in the background too**: ask Claude to search or find the latest on something, and `gh44-researcher` answers from primary sources with links while you keep talking.
- **Your rules apply without being asked**: they load by themselves, the plan places files by `structure.md`, and lint and the verifier check the result.

<br>
<br>

## Skills

<br>

### Mine

In workflow order. _You type_ = only runs when you call it. _Auto_ = Claude also loads it when the work matches.

| Skill                                          | Starts   | What it does                                                                                                                                                                                                    |
| ---------------------------------------------- | -------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `/gh44-clarify [ticket]`                       | You type | Reads the ticket, then runs Matt's `grilling` unchanged.                                                                                                                                                        |
| `/gh44-plan [ticket]`                          | You type | Goal, approach and tasks from the conversation or a ticket; suggests a split when it is too big.                                                                                                                |
| `/gh44-prototype [question]` | You type | Throwaway UI or state variants on a `prototype/<name>` branch, via Matt's `prototype`. |
| `/gh44-improve-codebase-architecture [area]` | You type | Runs Matt's `improve-codebase-architecture`: an HTML report of refactors worth doing, then `grilling` on the one you pick. Follows `structure.md`, writes no docs to the repo unasked, hands over to `/gh44-plan`. |
| `/gh44-implement [ticket] [--worktree [name]] [--here] [--security] [--ui]` | You type | Hands the plan to the background implementer (or builds here with `--here`), then verifies, reviews and reports. `--security` and `--ui` add the security and browser reviewers to its review. |
| `/gh44-debug`                                  | Auto     | Runs Matt's `diagnosing-bugs` for hard bugs, slowdowns and Sentry issues; an obvious cause is fixed directly.                                                                                                                                                      |
| `/gh44-code-review [pr] [--security] [--ui]` | Auto     | Reviews a PR, branch or local changes: bugs, broken flows, regressions, accessibility and broken styling first, security with `--security` or when the change alters login, sessions, permissions, passwords, secrets, tokens, payments or uploads, then the ticket, the repo's standards, mine as backup, and nits. Two or three reviewers in parallel, then a fresh one tries to disprove the bugs and security findings. Reads code only; `--ui` (or "check the UI too") adds two reviewers that open the app in a browser, for a page worth the extra cost. Short lowercase comments. Someone else's PR: pending review or approve with comments. Yours: applies what you pick. |
| `/gh44-resolve-conflicts <pr>`                 | You type | Merges the base in, shows the resolutions, pushes after you approve.                                                                                                                                            |
| `/gh44-create-pr`                              | Auto     | Verifies, commits, pushes, opens the PR; Matt's `pr` writes the body.                                                                                                                                           |
| `/gh44-address-review [pr]`                    | You type | Works through review comments and failing CI on your PR; pushes on "ship", replies left pending.                                                                                                                 |
| `/gh44-handoff [next focus]`                   | You type | Runs Matt's `handoff`, then prints the commands to continue in a fresh session.                                                                                                                                 |
| `/gh44-learn review` · `retro` · `<text>`      | You type | `review` goes through the inbox and the rules in one table; `retro` looks back over a chat; `<text>` learns it now (see [Learning](#learning)).                                                                                                                                                      |

<br><br>

<br>

### Matt Pocock's

Installed unchanged from [`upstream-skills.txt`](upstream-skills.txt) and updated every week by a hook, which overwrites local edits: changes go in a `gh44-*` wrapper. Update right away with `hooks/update-upstream.sh --now`.

| Skill                | Used by                                                               |
| -------------------- | --------------------------------------------------------------------- |
| `grilling`           | `/gh44-clarify`                                                       |
| `handoff`            | `/gh44-handoff`                                                       |
| `tdd`                | `/gh44-implement` for every slice, and Claude for any test-first work |
| `codebase-design`    | `tdd` and `/gh44-improve-codebase-architecture`                       |
| `pr`                 | `/gh44-create-pr`, and Claude whenever it writes a PR body            |
| `writing-for-agents` | `/gh44-learn`, and Claude when writing skills, rules or a `CLAUDE.md` |
| `prototype` | `/gh44-prototype`, and Claude when you ask to try out a UI or a state model |
| `diagnosing-bugs` | `/gh44-debug` |
| `improve-codebase-architecture` | `/gh44-improve-codebase-architecture` |
| `/wait-what` | You, when an answer did not land: Claude explains it again in plain English |
| `/to-questionnaire` | You, when someone else has to decide: writes the questions to send them as a Markdown file in the current folder |

<br>

### Design

[Impeccable](https://github.com/pbakaus/impeccable) by [Paul Bakaus](https://www.paulbakaus.com): one skill with a command per design job. `install.sh` runs its own installer, which also adds its subagents and a hook that checks UI edits. Update with `npx impeccable update --global`. Docs: [impeccable.style/docs](https://impeccable.style/docs).

| Command                          | What it does                                                    |
| -------------------------------- | --------------------------------------------------------------- |
| `/impeccable init`               | Once per project: writes `PRODUCT.md`, which every command reads |
| `/impeccable shape <target>`     | Plans the UX before code                                        |
| `/impeccable critique <target>`  | Scored UX review, with what to fix first                        |
| `/impeccable audit <target>`     | Accessibility, performance, theming and responsive checks       |
| `/impeccable animate <target>`   | Adds transitions and interaction feedback                       |
| `/impeccable harden <target>`    | Errors, i18n, overflow and edge cases                           |
| `/impeccable polish <target>`    | Final pass before shipping                                      |

Type `/impeccable` alone for the full list.

<br>

### Agents

Each runs in its own context and returns only a result. The long ones run in the background, so you keep talking to Claude while they work.

| Agent              | Started by                                        | Does                                                                                                   | Returns                                                       |
| ------------------ | ------------------------------------------------- | ------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------- |
| `gh44-implementer` | `/gh44-implement`                                 | Builds the approved plan slice by slice (`tdd`, typecheck, tests) in the background. Never commits.   | Done or blocked, the slices built, what changed from the plan |
| `gh44-researcher`  | You asking to search or find the latest on X      | Reads official docs, changelogs and releases, newest first. Read-only; skips your `CLAUDE.md` and rules | A short answer, cited details, whether it affects your rules  |
| `gh44-verifier`    | implement, create-pr, code-review                 | Runs the repo's typecheck, lint and related tests for the changed packages                             | `PASS`, or the failures                                       |
| `gh44-code-reviewer` | implement, code-review                          | Reads the change for bugs and regressions, or against the ticket and standards; or tries to disprove what was found. Read-only | The numbered review, or a verdict per finding |
| `gh44-security-reviewer` | implement, code-review, with `--security` or when the change alters login, sessions, permissions, passwords, secrets, tokens, payments or uploads | Reads the change for what someone could abuse. Read-only | The numbered security findings |
| `gh44-ux-reviewer` | implement, code-review, only with `--ui` | Does the ticket's task in a browser like a visitor: dead ends, states, copy, keyboard, phone. Submits forms only on test data | Where a visitor gets stuck, and what was not checked |
| `gh44-ui-reviewer` | implement, code-review, only with `--ui` | Compares screenshots (desktop and phone, light and dark) with the tokens and neighbouring components | What looks broken or foreign, and what was not checked |

**The browser, only with `--ui`:** the UX and UI reviewers use what is already there: the repo's own Playwright, a copy in the npx cache, or Impeccable's screenshots. With none of them, or when a page needs a login, the review says "not checked" instead of passing it. See which one works: `node ~/.claude/skills/gh44-code-review/browser.mjs`.

**While the implementer runs:** talk and plan with Claude as usual. When you agree on a change, Claude sends it to the running implementer, or resumes it with the change if it already finished. When it reports blocked, Claude asks you and passes your answer on. Claude leaves the code alone meanwhile, so the two never edit the same files.

<br>
<br>

## Rules, lint and hooks

<br>

### Rules

[`rules/`](rules/) load in every session: [`communication`](rules/communication.md), [`workflow`](rules/workflow.md), [`precedence`](rules/precedence.md) and [`learning`](rules/learning.md).

[`code`](rules/code.md) and [`structure`](rules/structure.md) have `paths:` frontmatter, so they load only once Claude reads or writes a JS or TS file. `/gh44-plan` and `gh44-implementer` read them up front, because a new file would otherwise be written before they load.

<br>

### Lint

[`lint/`](lint/) turns my conventions into ESLint rules: `typescript-eslint`, `@eslint-react` and `testing-library` rules first, custom `brain/` rules only where no plugin fits. Every TS edit is fixed quietly, so the red → green loop runs uninterrupted; what is left is reported at the end of the turn and Claude fixes it. **A rule the repo already configures turns mine off.**

| Area              | Rules                                                                           |
| ----------------- | ------------------------------------------------------------------------------- |
| Types             | No `any`, no `as` assertions, no `enum`, `interface` only for props (else auto-fixed to `type`), no lint-disable comments |
| Naming            | `is*`/`has*`/`should*` booleans, `handle*` handlers, `<Component>Props`, `[x, setX]` state, `*Ref`/`*Id`/`*Context` names, `use*` only for hooks |
| Functions & hooks | Params object for 2+ parameters, no hook destructuring, no `useEffect`, rules of hooks, no empty `catch`, no `console` except `error`/`warn` |
| JSX               | Function components, no components defined inside components, no nested ternaries, keys present, unique and not the index, no leaky `&&`, no useless fragments, no stray `$`/`;`/`//` text, pure render, no `setState` during render |
| Security          | No `javascript:` URLs, `target="_blank"` gets `rel="noreferrer"` (auto-fixed) |
| Structure         | Sorted imports, re-export-only `index` files, no generic folders, pure `utils/` |
| Tests             | `userEvent` over `fireEvent`, `screen` queries, no `container` or DOM node access |

<br>

### Hooks

[`hooks/`](hooks/), all shell:

| When            | Hook                                     | Does                                                                                                                     |
| --------------- | ---------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| Session start   | `budget-check.sh`                        | Suggests `/gh44-learn review` when the always-loaded rules pass 160 lines or the inbox holds 10 items                                             |
| Session start   | `update-upstream.sh`                     | Once a week, updates the upstream skills in the background; the next session reports what changed, with a diff             |
| Every prompt    | `capture-corrections.sh`, `mark-turn.sh` | Saves short corrections to the inbox for `/gh44-learn review`; marks the turn start                                                               |
| After a TS edit | `check-code.sh`                          | Fixes what ESLint can, quietly                                                                                           |
| End of turn     | `check-changed.sh`                       | Reports what is left in the TS files changed this turn                                                                   |
| Implementer done| `report-changed.sh`                      | `gh44-implementer` runs it before reporting: what is left in the changed lines of uncommitted TS files                   |
| New worktree    | `prepare-worktree.sh`                    | Branch from `main`, copies `.env*` files, installs deps. Used by `--worktree`, `/gh44-resolve-conflicts` and your editor |

<br>

### Permission rules

`install.sh` adds these to `permissions` in `~/.claude/settings.json`, so they hold in every repository. The list is `PERMISSIONS` in [`lib/setup.sh`](lib/setup.sh).

| Rule | What | Why |
| --- | --- | --- |
| Blocked | `git reset --hard`, `git clean`, `git restore`, `git checkout .` and `-- <file>`, `git stash drop` and `clear` | `/gh44-implement` leaves work uncommitted, and git cannot bring it back |
| Asks you first | `gh pr merge` | Merging stays with you |
| Blocked | Reading `.env` and `.env.local` | Secrets stay out of the chat |

They match the command text, so they stop accidents, not every way to do the same thing. Run a blocked command yourself with `! <command>`. `git restore --staged` is blocked too; `git reset <file>` unstages instead.

<br>

### Worktrees

`/gh44-implement ABC-123 --worktree` builds in `.worktrees/ABC-123` on its own branch (`--worktree <name>` picks the name; an existing one is reused).

- **Terminal:** run it from the main checkout; the session moves into the worktree.
- **Editor:** a session cannot move windows, so create the worktree in the editor first, named after the ticket, and run the command in its window. Point the editor's worktree hook at `<gh44>/hooks/prepare-worktree.sh <worktree> <main checkout>` so it is ready before the agent starts.

A repo's git-excluded `.worktree-setup.sh` replaces the default setup.

<br>
<br>

## Learning

Corrections collect in an inbox while you work. One command turns them into rules, and rules a linter can check into lint rules.

**Budget.** `CLAUDE.md` plus the `rules/` files without `paths:` load into every session, so every line costs tokens on every turn and thins attention on the rest. They stay at 160 lines or fewer. Lint rules cost no tokens, so moving a rule into lint frees budget.

| When | What happens |
| --- | --- |
| You correct Claude | Saved to `inbox.md`: a short prompt starting with _don't, never, always, stop, prefer_ or _not like this_ by a hook, anything else by Claude. Claude does the task; no rule is written yet. |
| You paste a note or link into `inbox.md` | Reviewed with the rest. |
| `/gh44-learn <text>` or "learn this" | Written now, committed and pushed. Claude asks first only when unsure. |
| `/gh44-learn review` | Goes through the inbox, sweeps the rules for anything lint can check, and finds duplicates, stale rules and budget overruns. One table, one row per finding: **add**, **lint**, **merge**, **remove**, **move** or **drop**. Answer `all`, numbers or an edit; picks are applied, tested, committed and pushed, and the inbox is emptied. |
| `/gh44-learn retro` | Looks back over a chat for friction nobody corrected and proposes fixes in the same table. Gaps in a team repo come back as suggestions only. |
| Session start | A note suggests `/gh44-learn review` when the inbox holds 10 items or the rules pass 160 lines. |

Every change is recorded in [`log.md`](log.md).

<br>
<br>

## Install and uninstall

**Needs:** git, and Homebrew (winget on Windows). The installer offers to install Node, pnpm and `gh` when they are missing, and to log in to GitHub. Then open a new Claude Code session.

```bash
gh44/install.sh                  # guided, safe to run again
gh44/install.sh --reconfigure    # ask everything again, to turn parts on or off
gh44/install.sh --yes            # ask nothing: saved answers, else the defaults
gh44/install.sh --check          # check that everything works, change nothing
gh44/uninstall.sh                # remove links, hooks and upstream skills, keep the repo
gh44/uninstall.sh --remove-repo  # also delete the repo
```

`install.sh` installs `jq` and the lint packages, links `CLAUDE.md`, `rules/` (as `~/.claude/rules/gh44`, so other tools' rules stay out of the brain), skills (flat, out of their group folders) and agents into `~/.claude`, installs the skills in `upstream-skills.txt`, registers the hooks, adds the [permission rules](#permission-rules), and ends with the same checks as `--check`. It keeps your own `CLAUDE.md`, stops before linking anything when another real file is in the way, and backs up `settings.json`.

| Optional part | Without it |
| --- | --- |
| `improve-codebase-architecture` | `/gh44-improve-codebase-architecture` is not linked either |
| `wait-what`, `to-questionnaire` | Nothing else changes, they stand alone |
| `impeccable` | No design commands, subagents or UI check hook |
| `lint` | No ESLint fixes or reports on edits; the rules in `rules/` still apply |

Answers are saved in `~/.claude/.gh44-brain.json`. A later run asks only when something new was added, and the weekly update leaves parts that are off alone. To make another upstream skill optional, add `optional <description>` to its line in `upstream-skills.txt`.

`uninstall.sh` removes only what gh44-brain added: permission rules you wrote stay, an Impeccable you installed yourself stays, and so does its engine folder `~/.impeccable`. `--remove-repo` refuses when something would be lost: uncommitted changes, unpushed commits or inbox items.

```text
gh44/
├── CLAUDE.md            # linked to ~/.claude/CLAUDE.md
├── skills/
│   ├── think/           # clarify, plan, prototype, improve-codebase-architecture
│   ├── build/           # implement, debug
│   ├── ship/            # create-pr, address-review, resolve-conflicts, code-review
│   └── meta/            # learn, handoff
├── rules/  agents/  hooks/  lint/  tests/
├── upstream-skills.txt  # Matt's skills and Impeccable, installed from their repos
├── install.sh  uninstall.sh
├── lib/                 # shared by both, plus the install check
├── log.md               # every rule learned
└── inbox.md             # captured corrections (gitignored)
```

<br>
<br>

## With Herdr

If you use the [Herdr app](https://herdr.dev), [gh44-omnia](https://github.com/gentrithalili1/gh44-omnia) sets up a layout where the workflow runs from a **Work panel**: your Linear tickets and GitHub PRs, each with a button that starts the next skill in its own Claude tab.

<br>
<br>

## Credits

Some skills are adapted from, or call, [Matt Pocock's skills](https://github.com/mattpocock/skills) (MIT). See [`NOTICE`](NOTICE).

Design work runs on [Impeccable](https://github.com/pbakaus/impeccable) by [Paul Bakaus](https://www.paulbakaus.com) (Apache 2.0), installed unchanged from its own installer.
