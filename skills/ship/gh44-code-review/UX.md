# UX

Find where a visitor gets stuck, lost or misled. Use the running app: open the pages as [`BROWSER.md`](BROWSER.md) says. Reading the code for broken logic, labels and roles is `BUGS.md`; this file is what only shows in use.

## 1. Do the task

From the ticket and the PR body, write down who the visitor is and what they came to do, before reading the diff. No ticket: take the task from what the page offers.

Do that task from where they really start, not from the changed page's URL, and go one step past the end. Then repeat it as everyone else who meets this change, such as a guest, a first-timer or another role or plan, and once at phone width.

At every step ask: do they know where they are, what to do next, and whether the last thing worked?

Done when every task has a verdict for each of those visitors, or is not checked with the reason.

## 2. Check every changed page

- **Dead ends:** a page, dialog, message or empty list without a next step or a way back; back or reload that throws away their work.
- **States:** loading, empty, error and success. Bring each one up (delay, fail or empty the response) and check it says what happened and what to do now.
- **Mistakes:** a wrong or missing value: is the message next to the field, does it say how to fix it, is what they typed still there. Something that cannot be undone asks first or offers undo.
- **Copy:** short, clear, in the words the rest of the app uses. A button says what it does.
- **Keyboard:** the task with Tab, Enter and Escape only: focus is visible, follows the reading order, enters a dialog and comes back.
- **Names:** the accessibility snapshot gives each control the name a visitor would call it.
- **Phone:** everything the task needs is reachable at phone width, easy to tap, and not hidden behind hover.

Before reporting, do it a second time and look at how a neighbouring page of the app does the same thing: an existing pattern of the app is fine, however unusual.

Done when every changed page has been checked against the whole list.

## The bar

Every finding names its **stuck point**: which visitor, at which step, and what they are left with.

- 🔴 the visitor cannot finish the task, loses their work, or is told something untrue.
- 🟡 they finish, after a detour, a guess or a second try.
- **Side note** (`E1`, `E2`), not a numbered item: taste, an idea for a better flow, a problem you could not repeat, or one already on the base that this change neither worsens nor sets out to fix.

"Could be clearer" without a stuck point is a side note.
