---
name: gh44-learn
description: 'Save how the user works into the brain repo. Use when the user says "learn this" or "remember this", or runs /gh44-learn review, /gh44-learn retro or /gh44-learn <lesson>.'
---

# Learn

The brain repo is the parent of the folder `~/.claude/rules/gh44` links to (`dirname "$(readlink ~/.claude/rules/gh44)"`). Write files only there, except for route 1 below.

**Push** below means `git push`, unless `~/.claude/.gh44-brain.json` has `"learning": "local"`: then commit only.

Corrections collect in `inbox.md` during work; `/gh44-learn review` turns them into rules. Only "learn this" or `/gh44-learn <lesson>` writes a rule on the spot.

## Commands

### `/gh44-learn review`: go through the inbox and the rules

One run over three sources, one table, the user's picks.

1. **Inbox.** Every item below `<!-- items below -->` in `inbox.md`: corrections the hook or Claude saved, plus notes and links the user pasted. Read links with the right tool: Artifact `read` for claude.ai artifacts, WebFetch for other URLs. An item that is no lasting rule (venting, a one-off task note) is a **drop** row.
2. **Lint sweep.** Every rule a linter could check, so coding and review stay deterministic. Sources: every line of `rules/*.md`, the checks in `BUGS.md`, `SECURITY.md` and `STANDARDS.md` in `skills/ship/gh44-code-review/`, `log.md`, and the user's review comments on PRs updated in the last 30 days (`gh search prs --reviewed-by=@me --updated=">=<date 30 days ago>"`). Pick each lint rule as route 2 says.
3. **Cleanup.** `CLAUDE.md`, every `rules/*.md` and every `skills/*/*/SKILL.md`: duplicates to merge, contradictions, stale or no-op rules, "never" rules to rewrite as the behaviour to follow (keep "never" only for a hard guardrail, paired with the positive target). When `CLAUDE.md` plus the unscoped `rules/` files is over 160 lines after the lint rows, move the most topic-specific rules into skills.

Done when every inbox item, every rules line and every check in those three review files has been checked. Route each finding through "Route each lesson" below, then show one table, most valuable first, at most 10 rows per round:

```md
add · new rule · lint · becomes a lint rule, rule text deleted · merge · remove · move · to a skill · drop · inbox item, no rule

| # | Action | What | Where |
|---|---|---|---|
| 1 | add | revert only what the user asks | rules/workflow.md |
| 2 | lint | named exports only | import/no-default-export · auto-fix no · deletes code.md:9 |
| 3 | drop | inbox: "stop this, what is happening" | venting, no rule |
```

Below the table, give the exact new text of each add, merge and move row, keyed by `#`. Then ask the user to answer with `all`, the numbers to apply, or an edit per number. Apply the user's picks; the next round carries the rest. When the rounds are done, delete every item shown from `inbox.md`, applied or not, except one whose link could not be read: keep it and say so.

### `/gh44-learn <lesson>` or "learn this": write now

When the user runs `/gh44-learn <lesson>`, or says "learn this" or "remember this", and you are very sure of the wording and place, write it, commit, push and report it in one line, without asking. When unsure, ask one question with the exact text and where it goes (Approve, Reject; the user edits through Other).

### `/gh44-learn retro [session]`: look back

Look back over this session, or the one the user names (search the session logs on this machine), for friction the user never corrected. Find candidates in these categories:

- **Navigation**: a file or fact that took long to find → a pointer in the right `CLAUDE.md`/`AGENTS.md` or skill.
- **Missed check**: a mistake lint, types or a test could have caught → route 2. Read the repo's own check scripts and CI first: an existing check that is unwired or broken is the finding.
- **Missed review**: a mistake `gh44-code-review` should have flagged → a line in its `BUGS.md`, `SECURITY.md` or `STANDARDS.md`, or route 2 when it is mechanical.
- **Tool economy**: an expensive or repeated tool call → a cheaper command, script or hook.
- **Information access**: something Claude could not see (dev server logs, a service) → a way to reach it.
- **No-op**: a rule or skill line that changed nothing this session → remove it.

A gap in the team's repo (no CI lint, a missing pointer in its `AGENTS.md`) is a suggestion for the team: list it, never edit their files. Show the candidates in the review table and ask the same way.

## Apply

1. Write the picked changes as "Write the rule" says.
2. When lint or hooks changed, run `for test in tests/*.test.sh; do bash "$test"; done` and fix until they pass.
3. Commit and push in the brain repo. Commit there only after the user's picks or a "learn this".

## Route each lesson (first match wins)

Test every lesson against route 2 first: when lint can catch even part of it, that part is a **lint** row.

1. **Repository-specific** (true only because of one repo's setup: its tooling, folders, team, product or internal services, for example "use oxfmt, not prettier" in a repo that ships oxfmt): do not put it in the brain. Save it to the current project's auto-memory and say so. If it would hold in any repo the user works in, it is not route 1. A repo-specific skill goes in that repo's skills folder, listed in `.git/info/exclude`; never in the brain. When a repo's convention conflicts with one of my lint rules, add the rule id to `rulesOff` in that repo's `.gh44.json`, also listed in `.git/info/exclude`.
2. **Script-checkable** (a command, file pattern or tool call that must always or never happen): propose the check in one line. A code rule becomes an ESLint rule in `lint/eslint.config.js`: first an existing rule from ESLint, `typescript-eslint`, `@eslint-react` or `eslint-plugin-testing-library` that works without type info, otherwise a new `brain/` rule in `lint/rules/index.js`; either way with a test in `tests/lint.test.sh`. A command to block or ask about first becomes a rule in `PERMISSIONS` in `lib/setup.sh`; any other command or tool-call pattern becomes a hook in `hooks/`, registered in `install.sh`. Lint owns what it enforces: delete the matching rule line from `rules/`, `CLAUDE.md` or the skill, and write none for a new lesson. When a hook enforces a rule, keep the rule line and append `(enforced by hooks/<name>)`.
3. **Applies to code files**: add it to `rules/code.md` or `rules/structure.md`, which `paths:` frontmatter loads only next to JS and TS files. Another file type gets its own `rules/<topic>.md` with its own `paths:`.
4. **Applies to some work only** (a framework or task type): add it to the matching `skills/<group>/gh44-<topic>/SKILL.md`. If no skill matches, create `skills/<group>/gh44-<topic>/SKILL.md` in the group that fits (`think`, `build`, `ship`, `meta`; every brain skill starts with `gh44-`). Its description must say when to load it. Add the skill to `## Topic skills` in `CLAUDE.md`, then run the brain repo's `install.sh` to link it.
5. **Applies to every session**: add it to the matching `rules/<topic>.md` (precedence, communication, workflow, learning), or create a new topic file. Keep `CLAUDE.md` to who I am and the skill list.

## Write the rule

- Call the Skill tool with "writing-for-agents" first.
- Write one imperative line, concrete. Add an example only when the rule is unclear without one.
- Search the target file first. If a rule overlaps, merge into it. If a rule contradicts, replace it and mention the old one.
- Search `log.md` too. If the same lesson was learned before, the text is not working: propose a route 2 check instead of rewording it.
- Keep `CLAUDE.md` plus the `rules/` files without `paths:` at 160 lines or fewer in total. If an addition would go over, scope it with `paths:` or move it into a skill.

## Record

Append one line to `log.md`:

`- YYYY-MM-DD | <file> | <added|merged|replaced|removed> | <rule> | <why, source>`

## Report

After writing, report one line per lesson with the commit, for example `Learned: rules/code.md +1 (a1b2c3d)`, and name every new file.
