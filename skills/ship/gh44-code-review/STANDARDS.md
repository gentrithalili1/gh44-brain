# Ticket and standards

## Ticket

Against each acceptance criterion: missing or partial, done but wrong, or behavior nobody asked for. Quote the criterion. Missing or wrong is 🔴, unasked behavior is 🟡. Without a ticket or plan, say "no spec found".

## Standards

The repo comes first and the user's standards are the backup: where the repo documents or clearly follows a convention, it wins. Skip what tooling enforces (lint, types, formatting, the user's lint hooks).

1. **The repo's standards:** `CLAUDE.md` / `AGENTS.md` (root and in the changed folders), `CONTRIBUTING.md`, `CODING_STANDARDS.md`, `.cursor/rules/` and docs about conventions. List them before reading the diff. A break of a documented rule is 🟡, or 🔴 when it causes harm.
2. **The user's standards, where the repo is silent:** `~/.claude/rules/gh44/code.md` and `~/.claude/rules/gh44/structure.md`, the placement of every new, moved or renamed file and hard-coded styling values where a token exists included. A break is 🟡.
3. **The user's habits**, 🔵 or 🟡:
   - comments that repeat the code, narrate the ticket or explain history
   - code that already exists in the repo or a shared package, or is written twice in this change: grep for it, link it, ask to reuse it
   - a new request for data that is already in props, a fragment or the cache (🔴)
   - something that may not be needed: a `try/catch`, a wrapper, an extra field, an unfamiliar pattern. Ask a short question
   - code that is hard to read: a long condition, a name that hides what it does. Sketch the fix
4. **Nits**, ⚪: a typo, a leftover `console.log`, commented-out code, an unused prop, a name that does not match its siblings.

Leave out tests, import order and i18n, unless something is broken.

Done when every changed file has been checked against 1-4.
