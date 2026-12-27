---
name: gh44-code-review
description: "Review a PR, a branch or local changes for bugs, regressions, accessibility and security issues, then the ticket, the repo's standards and the user's. Use when the user runs /gh44-code-review, or asks to review code and the repository or its team has no review skill."
argument-hint: "[PR | ref] [--security] [--ui]"
---

# gh44 code review

Find the issues that matter: what the change breaks first, then how it is written.

- [`BUGS.md`](BUGS.md): bugs, broken flows, regressions, accessibility, broken styling.
- [`SECURITY.md`](SECURITY.md): what the change lets someone abuse. Runs with `--security` or when the user asks for it in words ("check security too"). Without that, it runs only on a **security trigger**: the diff changes how login, sessions, permissions, passwords, secrets, tokens, payments or uploads work. Code that only sits near one, such as a component showing the logged-in user's name, is not a trigger.
- [`BROWSER.md`](BROWSER.md): UX and UI in the running app, only with `--ui` or when the user asks for it in words ("check the UI too"). Otherwise leave it unread.
- [`STANDARDS.md`](STANDARDS.md): the ticket, the repo's standards, the user's standards as backup, nits.

## Input

- A PR link or number: `gh pr diff <n>` and `gh pr view <n> --json title,body,author,headRefName,headRefOid`.
- A PR the user already reviewed (the user's threads or reviews exist on it): read [`FOLLOW-UP.md`](FOLLOW-UP.md) and run it first, then review only the commits since the user's last review (`git diff <the user's last review's commit>..<head>`).
- A fixed point (a commit, tag or branch, "since abc123"): `git diff $(git merge-base <ref> HEAD)`, plus untracked files as below.
- Nothing given: the current branch against its base, `git diff $(git merge-base origin/main HEAD)`, plus untracked files (`git ls-files --others --exclude-standard`), each read in full as a new file.

Before reading or dispatching, check that the PR or ref resolves and the diff or untracked list is non-empty; otherwise stop and say which one failed.

For a PR, run `git fetch origin pull/<n>/head` and read files at its head: `git show <headRefOid>:<path>`, `git grep <text> <headRefOid>`. The checkout may be on another branch. The base commit comes from GitHub, since a local `main` can be stale: `gh api repos/{owner}/{repo}/compare/<baseRefName>...<headRefOid> --jq .merge_base_commit.sha`. Check that `git diff --stat <base> <headRefOid>` lists the PR's own files.

Read the changed files around each hunk before commenting.

## Review

Unless you are a reviewer agent:

1. **Find the spec**, first match wins: the approved plan's acceptance criteria in this session; a spec path the user passed; the ticket linked in the PR body or named in the branch or commit messages (`ABC-123`, `#123`), read-only from Linear or GitHub; a file under `docs/` or `specs/` that matches the branch or feature. Nothing found: ask the user once where it is; if there is none, review without it.
2. **Dispatch** two `gh44-code-reviewer` agents in parallel, one for `BUGS.md` and one for `STANDARDS.md`, plus `gh44-security-reviewer` with `--security` or on a security trigger, each with the input, the base and head commits, and the spec. With `--ui`, also do what `BROWSER.md` says.
3. **Challenge**: when there are 🔴 or 🟡 bugs or security findings, dispatch one fresh `gh44-code-reviewer` in challenge mode with all of them, and apply its verdicts.
4. **Merge** into one review in the Output format: dedupe by `path:line` and issue (a bug that also breaks the ticket stays under Bugs, one that someone can abuse goes under Security), renumber, and show every finding. For a PR, read `headRefOid` again: when it moved, check each item against the new head, drop the fixed ones and say which commit was reviewed. Show it to the user, then Finish.

For a PR, also read the body, linked issues, screenshots and `gh pr view <n> --comments`, and skip what other reviewers already said.

## How to write the comments

- **Lowercase and nonchalant**: all lowercase, one short line, grammar optional. The issue and the ask, no reasoning chain. A bug names its trigger and result in that line, a security finding its abuse. Code identifiers keep their case.
- Ask, don't order: "can we…?", "wdyt?". "i hope i'm not missing something!" goes on at most one comment per review, the one where you really lack context.
- Pick a severity per comment: 🟡 non blocking for most, 🔵 suggestion for ideas, ⚪ nit for small polish, 🔴 must fix only for wrong data, extra requests or broken behaviour. Bugs use the bar in `BUGS.md`, security findings the one in `SECURITY.md`.
- One item per issue. Every posted comment stands alone: on a repeat, name the issue in a few words ("same here, read `country` from the entity?"), since posted comments lose the first one's context.
- Code sketches in plain fenced blocks, not GitHub `suggestion` blocks.
- Out-of-scope ideas: "separate ticket?".

Voice:

> double click on save saves twice, can we disable it while saving?
> if the request fails the modal still closes and the edit is lost no?
> extra request here, `country` is already on the entity no?
> can we move this to `utils/`? pure fn
> do we need the try/catch? hook already reports
> nit: typo `recieve`
> this one can go in `Thing.elements.tsx` i think

## Output

A legend line, then one table per section, `### Bugs`, `### Security`, `### Ticket`, `### Standards`, most severe first. Numbers run on across the tables, so the user picks items by number. Then the side notes, then a **Details** block keyed by number.

````md
🔴 must fix · 🟡 non blocking · 🔵 suggestion · ⚪ nit

**Flows walked:** edit phone → save → profile page · open profile as viewer

### Bugs

| # |   | Where | Comment | Trigger → result |
|---|---|---|---|---|
| 1 | 🔴 | `ProfileForm.tsx:58` | double click on save saves twice, can we disable it while saving? | second click before the response → duplicate entry |

### Security

| # |   | Where | Comment | Abuse |
|---|---|---|---|---|
| 2 | 🔴 | `updateProfile.ts:21` | any logged-in user can edit any profile by changing the id, can we check the owner? | logged-in user sends another `profileId` → edits that profile |

### Ticket

| # |   | Where | Comment | Source |
|---|---|---|---|---|
| 3 | 🔴 | `ProfileForm.tsx:30` | ticket says phone is optional, form still requires it | ABC-123 › "Phone is optional" |

### Standards

| # |   | Where | Comment | Source |
|---|---|---|---|---|
| 4 | 🟡 | `File.tsx:42` +1 | can we use the `useProfileQuery` wrapper here? | AGENTS.md › data fetching |
| 5 | ⚪ | `File.tsx:8` | leftover `console.log` | nits |

**Side notes**

- E1 `useThing.ts:12`: crashes on an empty list, no caller passes one today

**Details**

1. `src/pages/Profile/ProfileForm.tsx:58`
   ```tsx
   <Button disabled={saveProfile.isPending}>
   ```
2. `src/server/updateProfile.ts:21`
3. `src/pages/Profile/ProfileForm.tsx:30`
4. `src/components/File.tsx:42` · also at `src/components/File.tsx:57`
5. `src/components/File.tsx:8`
````

- **Flows walked:** the journeys checked, so the user sees what was covered.
- **Where:** file name and line only; `+n` when the issue repeats elsewhere.
- **Comment:** the exact text to post, one line, inline code only; escape `|` as `\|`.
- **Trigger → result**, **Abuse** and **Source:** short, for the user only; they never go into a posted comment.
- **Side notes:** from the bars in `BUGS.md` and `SECURITY.md`. Posted or applied only when the user names them (`E1`).
- **Details:** one line per item with the repo-relative `path:line` (clickable) and any `also at` paths; a code sketch goes in a fenced block under its line.
- A section with nothing to report says so in one line instead of a table. Security not run: "not run, no security trigger in the diff".

After a `---` line, end with a bold one-line verdict in the user's style: "lgtm 👍🏼", "clean job 🔥", or "few non-blocking comments, otherwise lgtm!". Without `--ui`, when the diff changes something a user sees, add one last line: "UX and UI not run, add `--ui` to include them". When security did not run and the diff touches user input reaching HTML, SQL, a shell, a URL or a file, personal data, config or dependencies, add: "security not run, add `--security` to include it".

## Finish

Whose code it is decides the ending. Compare the PR author (`author.login`) with `gh api user --jq .login`.

- **Someone else's PR:** read [`POSTING.md`](POSTING.md) and follow it: the user picks what goes to GitHub. Their code stays untouched.
- **The user's own PR, or local changes:** ask with the question tool: **Apply all** (recommended; notes drop or change items, for example `skip 3, 5`) or **Skip**. Apply the picked ones, then run the `gh44-verifier` agent. Done when it returns `PASS`.
