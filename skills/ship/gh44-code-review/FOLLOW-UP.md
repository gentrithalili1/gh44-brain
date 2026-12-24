# Follow-up

For someone else's PR the user already reviewed. Runs in this session.

1. **Gather** with `gh api graphql`: `reviewThreads` with `id`, `isResolved`, path, line and every comment's author, body and date; the user's reviews with their `commit.oid`. Keep all the user's unresolved threads, also those where the last comment is the user's: the author may have fixed them silently or ignored them.
2. **Take per thread**, after reading the code at that line on the head commit:
   - ✅ **fixed**: the ask is done, with or without a reply. Reply "nice, thanks!" or similar plus the fixing commit as a short link, and resolve. The commit: the one since the user's review that touched that line (`git log <the user's review commit>..<head> -L <line>,<line>:<path>`), linked as `[abc1234](<pr url>/commits/<full sha>)`.
   - 🤝 **agree**: their push back holds. Reply "fair, let's keep it", and resolve.
   - ↩️ **hold**: the issue stands. Reply with the reason in one line, keep open.
   - ❓ **answer**: they asked something. Answer it, keep open.
   - 🔔 **nudge**: no reply and no commit since the user's comment touched that line. Ping in one line ("this one still open?"), keep open.
3. **Show** one table, legend above, in the voice of "How to write the comments":

```md
✅ fixed · 🤝 agree · ↩️ hold · ❓ answer · 🔔 nudge

| # |   | Where | Their reply | Reply |
|---|---|---|---|---|
| 1 | ✅ | `File.tsx:42` | done, switched to `useProfile` | nice, thanks! [abc1234](…) |
| 2 | ↩️ | `useThing.ts:12` | it's needed for the modal | modal already gets it via props no? |
| 3 | 🔔 | `ProfileCard.tsx:8` | (no reply) | this one still open? |
```

Numbers run on into the review of new commits that follows, so one question covers both.

4. **Post** with the question in [`POSTING.md`](POSTING.md). Thread replies go into the same pending review: GraphQL `addPullRequestReview` (no `event`), then `addPullRequestReviewThreadReply` per thread with that review's id. Resolve the ✅ and 🤝 threads with `resolveReviewThread` only after the review is created; resolving shows at once, replies show when the user submits.
