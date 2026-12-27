# Security

Find what this change lets someone do, see or take that they should not. It runs only when the diff matches the security triggers in `SKILL.md`.

## 1. Follow the untrusted values

List every way in that the change adds or touches: route, API handler, server action, form, URL param, upload, webhook, message listener. For each, name who can reach it (anyone, a logged-in user, another customer, an admin) and which values they control.

Follow each value through the code to where it is used, on the client and the server. A check in the UI is not a check: find the one on the server.

Done when every way in has a verdict.

## 2. Check every hunk

- **Permissions:** a missing check, one that exists only in the client, or a record loaded by an id from the request without checking whose it is.
- **Secrets and personal data:** in code, logs, URLs, error reports, analytics, API responses, or the client bundle (`NEXT_PUBLIC_*`, `VITE_*`, server data passed to a client component). Give the `path:line` and leave the value out of the review.
- **Unsafe input:** user values reaching `dangerouslySetInnerHTML` or `innerHTML`, an SQL or shell string, an `href` or redirect target, a file path or upload, or a URL the server fetches.
- **Sessions:** tokens readable by scripts or sent to another site, cookies missing `HttpOnly`, `Secure` or `SameSite`, sessions that outlive logout, a cookie-authenticated write another site can trigger, a `postMessage` listener that skips the origin.
- **Trusted from the client:** a price, amount, discount, role, plan or user id the server should look up itself, a webhook without a signature check.
- **Dependencies:** each new or changed package and lockfile entry: is it the package they meant, where does it resolve from, does it run an install script, what does it get access to.
- **Weakened settings:** CORS, CSP, auth middleware, certificate checks or rate limits loosened or turned off.

Before reporting, look for what already stops it: framework escaping, middleware, a parameterized query, a validation schema. When a finding depends on how a library behaves, read its source or types first.

Done when every hunk has been checked against the whole list.

## The bar

Every finding names its **abuse**: who does what (the request, link or value they send, and the `path:line` it reaches) and what they get.

- 🔴 someone reads or changes data that is not theirs, runs code, takes over a session, pays the wrong amount, or gets a live secret.
- 🟡 a real abuse with a small gain, or one that needs an unlikely setup.
- **Side note** (`E1`, `E2`), not a numbered item: a possible issue without a proven path (for example, the server check lives in another repo), or one already on the base that this change neither worsens nor sets out to fix. Say what would settle it.

Advice without an abuse ("add rate limiting", "consider a CSP") stays out.

## Challenge

🔴 and 🟡 findings go through the Challenge section of `BUGS.md`, where the trigger is the abuse. One difference: an **unproven** security finding becomes a side note.
