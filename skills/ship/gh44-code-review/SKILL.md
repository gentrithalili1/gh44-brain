---
name: gh44-code-review
description: "Review code the way Gentrit (gentrithalili1) reviews: a PR, a branch or local changes, against the repo's standards, his rules and the ticket. Use when he runs /gh44-code-review, or asks to review code."
---

# gh44 code review

Two axes, reported separately so one cannot mask the other: **Standards** (does the code follow the rules that apply here?) and **Spec** (does it do what the ticket or plan asked?). The voice comes from his real review comments (57 comments on 31 PRs). Review what a person has to judge: anything tooling enforces (the repo's lint and types, and his lint hooks for casts, `any`, naming, effects, params, hook results, nested JSX ternaries, index keys and `&&` renders) is already covered, so skip it.

## Depth

- **Deep** (default): dig into the details, see Deep pass below.
- **Quick** (`--quick` or "quick" in the args): the diff and its hunks only. Skip the agent, the ticket, the Deep pass, taste 5-8 and smells. Report only 🔴 and clear rule breaks, at most 5 items. Done when every hunk is read once.
- **Split** (`--split`): big (>~400 lines) or risky diffs; about 3-4x the tokens of Deep. See Split below.

## Input

- A PR link or number: `gh pr diff <n>` and `gh pr view <n> --json title,body,author,headRefName,headRefOid`.
- A PR he already reviewed (his threads or reviews exist on it): run **Follow-up** below first, then review only the commits since his last review (`git diff <his last review's commit>..<head>`).
- A fixed point (a commit, tag or branch, "since abc123"): `git diff $(git merge-base <ref> HEAD)`, plus untracked files as below.
- Nothing given: the current branch against its base, `git diff $(git merge-base origin/main HEAD)`, plus untracked files (`git ls-files --others --exclude-standard`), each read in full as a new file.

Before reading or dispatching, check that the PR or ref resolves and the diff or untracked list is non-empty; otherwise stop and say which one failed.

Read the changed files around each hunk before commenting.

## Run in a fresh context

Quick runs inline; skip this section. Unless you are the `gh44-reviewer` agent, find the spec first, first match wins: the approved plan's acceptance criteria in this session; a spec path he passed; the ticket linked in the PR body or named in the branch or commit messages (`ABC-123`, `#123`), read-only from Linear or GitHub; a file under `docs/` or `specs/` that matches the branch or feature. Nothing found: ask him once where it is; if there is none, review without it. Dispatch the agent with the input, the depth and the spec's criteria, and wait for its review. Show its output to him unchanged, then do the Finish step yourself. With `--split`, run Split below instead of the single agent.

## Split

1. Dispatch 3 `gh44-reviewer` agents in parallel, each with the input, the spec and one focus:
   - **correctness**: Deep pass and Spec
   - **rules**: Standards 1-3
   - **taste**: Standards 4-6
2. As each returns, dispatch a `gh44-reviewer` in challenge mode on its 🔴 and 🟡 items.
3. Keep the items it confirms plus every 🔵 and ⚪. Merge, dedupe by `path:line` and issue, renumber, and show one review in the Output format. Then Finish as usual.

## Gather

- **Standards sources:** every file in the repo that says how code is written: `CLAUDE.md` / `AGENTS.md` (root and in the changed folders), `CONTRIBUTING.md`, `CODING_STANDARDS.md`, `.cursor/rules/`, and docs folders about conventions.
- **Spec:** the acceptance criteria passed in; without them, the Spec section says "no spec found".

- **PR context** (deep, PR input): the body, linked issues, screenshots, `gh pr view <n> --comments` and the commit list. Skip what other reviewers already said.

Done when you can list both before reading the diff.

## Deep pass

Exploit the details. For every changed hunk:

- **Callers:** grep the importers and callers of each changed export, prop or type; flag the ones the change breaks or forgets.
- **Edge cases:** empty, `null`/`undefined`, loading, error, a second click, a stale value after submit, a race between two requests.
- **PR claims:** each claim in the body or commit messages ("handles X", "no behaviour change") checked against the code.
- **Existing code:** grep the repo and shared packages before writing "re-created code", and link what exists.

Done when every hunk has its callers and edge cases checked.

## Standards: what to look for

Apply in this order of authority. A higher source wins: where the repo endorses something a lower one would flag, skip it.

### 1. Repo standards

Every place the diff breaks a documented repo rule. A documented rule can be Must fix.

### 2. File structure

Every new, moved or renamed file, checked against the repo's layout or, where it is silent, `~/.claude/rules/gh44/structure.md`:

- **Unit shape:** `Thing.tsx`, `Thing.test.tsx`, `index.ts`; `index.ts` only re-exports; `utils/` only pure files; `components/` and `hooks/` only units.
- **Elements:** presentational pieces in `Thing.elements.tsx`; a piece with a hook, handler, logic or copy in `components/`.
- **Placement:** one importer puts the file inside it; two or more put it in their lowest common folder.
- **Import direction:** component → hook → pure; no React, i18n or toasts in `utils/` or `types.ts`.
- **Homes:** copy in `messages.ts`, types in `types.ts`, constants in `utils/`, GraphQL beside its hook.

Done when every new or moved file has a verdict. A break here is 🟡 non blocking; it is a 🔴 only when the repo documents the rule.

### 3. His rules, where the repo is silent

His rules in `~/.claude/rules/gh44/code.md` and `~/.claude/rules/gh44/structure.md`: logic that could stand alone as a hook or util, long hook names, state lifted too high, boolean piles instead of a status union, non-exhaustive `switch`, boolean props instead of a `variant`, wrong element or missing cheap a11y (`div` with `onClick`, input without a label, icon-only button without `aria-label`, focus lost when a dialog closes, a control the keyboard can't reach), magic values, swallowed errors, floating promises, and code left dead by the change.

### 4. His taste, most frequent first

1. **Comments that repeat the code.** JSDoc or inline comments that restate the code, narrate the ticket or explain history: ask to remove them.
2. **Re-created code.** A type, util, constant or validator that already exists in the repo or a shared package: point to it and ask to reuse or export it. Two places that must stay in sync should share one constant.
3. **Extra requests.** A new query for data that is already in props, an existing fragment or the cache: ask to add the field to the existing query or read it from what is passed in.
4. **Wrong file.** Helper JSX, constants or non-hook logic in the wrong file inside a changed file (section 2 covers whole files).
5. **Is this needed?** An unneeded `try/catch`, an extra returned field, a rename that hides an API, an unfamiliar pattern: ask a short question, no fix needed.
6. **Readability.** A long condition becomes named booleans; a timer or rotation inside a component becomes its own hook. Sketch the fix in a plain code block.
7. **Behaviour.** If the change affects UI, say what to try locally and what could go wrong (stale error after submit, value overwritten on load).
8. **Modern React.** Prefer current APIs, for example `useEffectEvent` over a ref that mirrors a callback.

### 5. Smells

Fowler's smells (_Refactoring_, ch. 3), always 🔵 suggestion, named as a heuristic ("possible Data Clumps"):

- **Mysterious Name**: a name that does not reveal what it does or holds → rename it.
- **Duplicated Code**: the same logic shape in more than one hunk or file of the change → extract the shared shape.
- **Data Clumps**: the same few props or params travelling together → one type.
- **Primitive Obsession**: a string or number standing in for a domain concept → its own small type or union.
- **Repeated Switches**: the same `switch` or `if` chain on one union in more than one place → one `as const` map both share.
- **Speculative Generality**: options, params or abstractions the ticket does not need → inline until a real need shows.
- **Shotgun Surgery**: one logical change forcing scattered edits → gather what changes together.
- **Divergent Change**: one file edited for several unrelated reasons → split it.
- **Middle Man**: a component, hook or function that only passes through → call the real target.

He does not comment on tests, formatting, import order, i18n or styling tokens. Skip them unless something is broken.

### 6. Nits

Small things worth one line, always ⚪ nit: a typo in a name or copy, a leftover `console.log` or commented-out code, an unused import or prop, an inconsistent name next to its siblings, a needless fragment or wrapper.

## Spec: what to look for

Against each acceptance criterion: (a) missing or partial, (b) implemented but wrong, (c) behaviour nobody asked for (scope creep). Quote the criterion for each finding. Severity: missing or wrong is 🔴 must fix, scope creep is 🟡 non blocking.

## How to write the comments

- **Lowercase and nonchalant**: all lowercase, one short line, grammar optional. The issue and the ask, no reasoning chain. Code identifiers keep their case.
- Ask, don't order: "can we…?", "wdyt?". "i hope i'm not missing something!" goes on at most one comment per review, the one where you really lack context.
- Pick a severity per comment: 🟡 non blocking for most, 🔵 suggestion for ideas, ⚪ nit for small polish, 🔴 must fix only for wrong data, extra requests or broken behaviour.
- One item per issue. Every posted comment stands alone: on a repeat, name the issue in a few words ("same here, read `country` from the entity?"), since posted comments lose the first one's context.
- Code sketches in plain fenced blocks, not GitHub `suggestion` blocks.
- Out-of-scope ideas: "separate ticket?".

Voice:

> extra request here, `country` is already on the entity no?
> can we move this to `utils/`? pure fn
> do we need the try/catch? hook already reports
> nit: typo `recieve`
> this one can go in `Thing.elements.tsx` i think

## Output

A legend line, then one table per section, `### Standards` then `### Spec`, most severe first. Numbers run on across both tables, so he picks items by number. Then a **Details** block keyed by number.

````md
🔴 must fix · 🟡 non blocking · 🔵 suggestion · ⚪ nit

### Standards

| #   |     | Where            | Comment                                                            | Source                    |
| --- | --- | ---------------- | ------------------------------------------------------------------ | ------------------------- |
| 1   | 🔴  | `useThing.ts:12` | extra request every render, `country` is already on the entity no? | taste › extra requests    |
| 2   | 🟡  | `File.tsx:42` +1 | can we use the `useJobQuery` wrapper here?                         | AGENTS.md › data fetching |
| 3   | ⚪  | `File.tsx:8`     | leftover `console.log`                                             | nits                      |

### Spec

| #   |     | Where            | Comment                                                | Source                         |
| --- | --- | ---------------- | ------------------------------------------------------ | ------------------------------ |
| 4   | 🔴  | `JobForm.tsx:30` | ticket says salary is optional, form still requires it | ABC-123 › "Salary is optional" |

**Details**

1. `src/hooks/useThing.ts:12`
   ```ts
   const country = entity.country;
   ```
````

2. `src/components/File.tsx:42` · also at `src/components/File.tsx:57`
3. `src/components/File.tsx:8`
4. `src/pages/Job/JobForm.tsx:30`

````

- **Where:** file name and line only; `+n` when the issue repeats elsewhere.
- **Comment:** the exact text to post, one line, inline code only; escape `|` as `\|`.
- **Source:** short, for him only; it never goes into a posted comment.
- **Details:** one line per item with the repo-relative `path:line` (clickable) and any `also at` paths; a code sketch goes in a fenced block under its line.
- A section with nothing to report says so in one line instead of a table.

After a `---` line, end with a bold one-line verdict in his style: "lgtm 👍🏼", "clean job 🔥", or "few non-blocking comments, otherwise lgtm!". Quick mode adds `(quick check)` to it.

## Finish

Whose code it is decides the ending. Compare the PR author (`author.login`) with `gh api user --jq .login`.

- **Someone else's PR:** the Pending review below. Never edit their code.
- **His own PR, or local changes:** ask with the question tool: **Apply all** (recommended; notes drop or change items, for example `skip 3, 5`) or **Skip**. Apply the picked ones, then run the `gh44-verifier` agent. Done when it returns `PASS`.

## Follow-up

For someone else's PR he already reviewed. Runs in this session.

1. **Gather** with `gh api graphql`: `reviewThreads` with `id`, `isResolved`, path, line and every comment's author, body and date; his reviews with their `commit.oid`. Keep all his unresolved threads, also those where the last comment is his: the author may have fixed them silently or ignored them.
2. **Take per thread**, after reading the code at that line on the head commit:
   - ✅ **fixed**: the ask is done, with or without a reply. Reply "nice, thanks!" or similar plus the fixing commit as a short link, and resolve. The commit: the one since his review that touched that line (`git log <his review commit>..<head> -L <line>,<line>:<path>`), linked as `[abc1234](<pr url>/commits/<full sha>)`.
   - 🤝 **agree**: their push back holds. Reply "fair, let's keep it", and resolve.
   - ↩️ **hold**: the issue stands. Reply with the reason in one line, keep open.
   - ❓ **answer**: they asked something. Answer it, keep open.
   - 🔔 **nudge**: no reply and no commit since his comment touched that line. Ping in one line ("this one still open?"), keep open.
3. **Show** one table, legend above, in the voice of "How to write the comments":

```md
✅ fixed · 🤝 agree · ↩️ hold · ❓ answer · 🔔 nudge

| # |   | Where | Their reply | Reply |
|---|---|---|---|---|
| 1 | ✅ | `File.tsx:42` | done, switched to `useJob` | nice, thanks! [abc1234](…) |
| 2 | ↩️ | `useThing.ts:12` | it's needed for the modal | modal already gets it via props no? |
| 3 | 🔔 | `JobCard.tsx:8` | (no reply) | this one still open? |
````

Numbers run on into the review of new commits that follows, so one question covers both.

4. **Post** with the Pending review question. Thread replies go into the same pending review: GraphQL `addPullRequestReview` (no `event`), then `addPullRequestReviewThreadReply` per thread with that review's id. Resolve the ✅ and 🤝 threads with `resolveReviewThread` only after the review is created; resolving shows at once, replies show when he submits.

## Pending review

He approves what goes to GitHub: post only what he picks. Show him the full review first, then ask with the question tool, with the full review in each option's `preview` too, so he sees it while he picks. Notes on his pick edit the set before posting: `skip 2, 4`, `only 1, 3`, `3: <new text>`.

At least one comment:

1. **Pending review**: the comments go into a draft he submits on GitHub. Recommended when any item is 🔴.
2. **Approve with comments**: one call with `"event": "APPROVE"` and the verdict as `body`; posts at once. Recommended when nothing is 🔴.
3. **Skip**: post nothing.

No comments:

1. **Approve PR** (recommended): `gh pr review <n> --approve --body "<verdict>"`. Done when gh confirms the approval; reply with the PR link.
2. **Skip**: post nothing.

A pending review is a draft only he can see; he edits, picks Approve / Comment / Request changes and submits it on GitHub. Create it with one call and no `event` field, which is what keeps it pending (approve with comments adds `"event": "APPROVE"` and `"body"`):

```sh
gh api repos/{owner}/{repo}/pulls/{n}/reviews --method POST --input review.json
```

```json
{
  "commit_id": "<headRefOid from gh pr view --json headRefOid>",
  "comments": [
    {
      "path": "src/hooks/useThing.ts",
      "line": 12,
      "side": "RIGHT",
      "body": "extra request every render, `country` is already on the entity no?"
    }
  ]
}
```

- One inline comment per item, on its exact line; each `also at` location gets its own short comment that names the issue and the ask on its own.
- Body: the Comment cell and any code sketch from Details, unchanged, after a lowercase prefix: `nit: `, `non blocking: ` or `suggestion: `. A 🔴 item has no prefix.
- Use `start_line` + `line` for a comment on a range, `"side": "LEFT"` for a deleted line.
- Inline comments only land on lines inside the diff. Put any item outside it in the review `body` as `path:line` plus the comment.
- Write `review.json` to a temp dir and delete it after.
- GitHub allows one pending review per person per PR. On a 422 about an existing pending review, tell him to submit or discard it and offer to retry.

Done when the call returns `"state": "PENDING"` (or `"APPROVED"` for approve with comments): reply with the PR link and the count of comments posted; for a pending review, remind him to submit it on GitHub.
