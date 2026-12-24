# Posting to GitHub

The user approves what goes to GitHub: post only what the user picks. Show the user the full review first, then ask with the question tool, with the full review in each option's `preview` too, so the user sees it while the user picks. Notes on the user's pick edit the set before posting: `skip 2, 4`, `only 1, 3`, `3: <new text>`, `add E1`. Side notes stay out unless the user names them.

At least one comment:

1. **Pending review**: the comments go into a draft the user submits on GitHub. Recommended when any item is 🔴.
2. **Approve with comments**: one call with `"event": "APPROVE"` and the verdict as `body`; posts at once. Recommended when nothing is 🔴.
3. **Skip**: post nothing.

No comments:

1. **Approve PR** (recommended): `gh pr review <n> --approve --body "<verdict>"`. Done when gh confirms the approval; reply with the PR link.
2. **Skip**: post nothing.

A pending review is a draft only the user can see; they edit it, pick Approve / Comment / Request changes and submit it on GitHub. Create it with one call and no `event` field, which is what keeps it pending (approve with comments adds `"event": "APPROVE"` and `"body"`):

```sh
gh api repos/{owner}/{repo}/pulls/{n}/reviews --method POST --input review.json
```

```json
{
  "commit_id": "<headRefOid from gh pr view --json headRefOid>",
  "comments": [
    { "path": "src/hooks/useThing.ts", "line": 12, "side": "RIGHT", "body": "extra request every render, `country` is already on the entity no?" }
  ]
}
```

- One inline comment per item, on its exact line; each `also at` location gets its own short comment that names the issue and the ask on its own.
- Body: the Comment cell and any code sketch from Details, unchanged, after a lowercase prefix: `nit: `, `non blocking: ` or `suggestion: `. A 🔴 item has no prefix.
- Use `start_line` + `line` for a comment on a range, `"side": "LEFT"` for a deleted line.
- Inline comments only land on lines inside the diff. Put any item outside it in the review `body` as `path:line` plus the comment.
- Write `review.json` to a temp dir and delete it after.
- GitHub allows one pending review per person per PR. On a 422 about an existing pending review, tell the user to submit or discard it and offer to retry.

Done when the call returns `"state": "PENDING"` (or `"APPROVED"` for approve with comments): reply with the PR link and the count of comments posted; for a pending review, remind the user to submit it on GitHub.
