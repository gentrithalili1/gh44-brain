---
name: gh44-improve-codebase-architecture
description: Scan a codebase for refactors worth doing, show them as an HTML report, then grill the one you pick.
argument-hint: "[folder, feature or pain point; default: the most changed code]"
disable-model-invocation: true
---

Read `~/.claude/skills/improve-codebase-architecture/SKILL.md` and follow it, passing on the user's arguments. Its relative links resolve from that folder. These replace its own steps:

- **File placement:** every suggestion follows the repo's layout or, where it is silent, `~/.claude/rules/gh44/structure.md`.
- **Docs:** the repo stays unchanged. Read `GLOSSARY.md` and ADRs when they exist; offer a new term or ADR in chat and write it only after the user agrees.
- **Grilling loop:** call the Skill tool with "grilling" only. Done when the user confirms the shape of the refactor; then suggest `/gh44-plan`, which builds on it in this session.
