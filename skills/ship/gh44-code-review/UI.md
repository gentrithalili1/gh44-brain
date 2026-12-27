# UI

Find what looks broken or foreign to this app. Judge the screenshots, taken as [`BROWSER.md`](BROWSER.md) says, then find the line behind each problem in the diff.

## 1. Learn the design

Read where the app keeps its look: the theme or token file, the global styles, `DESIGN.md` when there is one, and the components next to the changed ones. Screenshot a neighbouring page or component the change did not touch: that is the yardstick, not your own taste.

Done when you can name the tokens and neighbours each changed element should match.

## 2. Look at every changed view

Screenshot each at desktop and phone width, in light and in dark when the app has both, with the states you can reach: hover, focus, disabled, open, long text, empty. Compare each with the yardstick:

- **Fits:** same colors, type sizes, radii, borders, shadows and icons as its neighbours.
- **Alignment:** edges, baselines and columns that nearly line up.
- **Spacing:** the same gaps for the same kind of thing, taken from the scale.
- **Overflow:** cut off, covered or wrapped badly, a page that scrolls sideways (`scrollWidth` over `clientWidth`).
- **Contrast:** compute it from the rendered colors: under 4.5:1 for text, 3:1 for large text and the edges of controls. Check each theme.

Done when every changed view has been looked at in every width and theme the app has, or is not checked with the reason.

## 3. Check every styling hunk

A hard-coded color, spacing, radius, font size or shadow where a token exists: name the token. This needs no browser, so do it even when no page could be opened.

Before reporting, look for the reason: a comment, a token, `DESIGN.md` or another place in the app that does the same makes it a choice, not a mistake.

Done when every styling hunk has been checked.

## The bar

Every finding names what is **seen** (the view, width and theme) and the token or neighbour it should match. A hunk finding without a screenshot names the token.

- 🔴 content or a control is cut off, covered or unreadable.
- 🟡 it visibly differs from its neighbours, misses the contrast bar, or hard-codes a value that has a token.
- **Side note** (`E1`, `E2`), not a numbered item: taste, an unusual choice that is consistent, or a problem already on the base that this change neither worsens nor sets out to fix.
