# Precedence

- On a conflict, the repository wins: its `CLAUDE.md` / `AGENTS.md`, rules and skills. Follow it and say so in one line.
- Team skills in `~/.claude` (JOIN: `make-pr`, `review-pr`, `join-*`) count as the repository's own only in that team's repositories (JOIN: a `join-com` git remote). There they win over a `gh44-*` skill that fits the same request; in every other repository use the `gh44-*` one.
- A `/gh44-*` command I type runs as typed.
- My rules win on communication, safety and alias imports (`code.md`).
