# Bugs

Find what this change breaks, or could break, for the people who use it.

## 1. Walk the flows

Start from the ticket and the PR body, before the diff. Name each user journey the change touches, with the step before and after it. A change without UI has journeys too: its callers, or the script that runs it.

Walk each one through the code: while data loads, the normal path, and when things go wrong (a failed, empty, late or repeated request; a double click, back, reload). Repeat it for each role, permission or flag state the change depends on.

Done when every journey has a verdict.

## 2. Check every hunk

- **Logic:** wrong condition, missing branch, wrong order, empty and missing values.
- **Async and state:** races, stale values or cache, a pending state that never clears.
- **Errors:** follow each failure to the user: swallowed, shown as success, or stopping work that still had to run.
- **Regressions:** read the old version (`git show <base>:<path>`) and name every behavior the new code lost. Grep the callers of each changed or deleted export, prop or type.
- **Accessibility:** what the change makes worse or adds without: keyboard use, focus, labels and names, semantic elements, status announcements.
- **Styling:** what looks broken: overflow, overlap, small screens, dark mode, long text, a missing state (hover, disabled, loading, empty). Suggest the fix.
- **Claims:** what the PR body or commits say, against the code.

When a finding depends on how a library behaves, read its source or types first.

Done when every hunk has been checked against the whole list.

## The bar

Every bug names its **trigger** (the `path:line`, user action or server response that causes it) and its **result** (what the user sees, or which data is wrong).

- 🔴 wrong or lost data, a crash, a blocked flow, or something that worked before and stops working for some users.
- 🟡 a real bug with a small or recoverable result.
- **Side note** (`E1`, `E2`), not a numbered item: a possible bug that nothing triggers today, or one already on the base that this change neither worsens nor sets out to fix.

A risk you checked and ruled out only because nothing triggers it today is a side note, so the user still sees it.

## Challenge

For an agent in challenge mode. Try to disprove each item: is the code path real, does the trigger reach it, does something else already handle it, did this change cause it? Return each with a one-line reason:

- **kept**: the code shows it. Correct the severity when it is off.
- **unproven**: reading cannot settle it. It stays, worded as a question.
- **side note**: it fits the side note rule above. Check the ticket and PR body before you call it "already on the base".
- **dropped**: the code disproves it.
