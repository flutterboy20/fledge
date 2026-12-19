---
name: pr
description: Open a GitHub pull request for the current feature or ticket branch, with a description written from the plan, tracker notes, test plan and the demo evidence (storyboard GIF, pairs, video, verified steps). Asks before pushing and before creating the PR.
argument-hint: "[feature | ticket-slug] [--draft]"
disable-model-invocation: true
---

# pr

Arguments: `$ARGUMENTS` (feature or ticket slug; default: from the branch name `feat/<f>` or `fix/<slug>`). Docs folder: `docs/features/<f>/` or `docs/tickets/<slug>/`.

Commands are written with `fvm`: drop it when the app has no `.fvmrc`.

## 1. Check
- `gh auth status` works and the repo has a GitHub remote. If not, say what's missing and stop.
- `git status --short` is clean. Uncommitted changes? List them and ask: commit them first (suggest a message), or open the PR without them? Never commit without a yes.
- Base branch: the one `feat/<f>` started from (usually `main`). An open PR for this branch already (`gh pr view`)? Offer to update its description instead.
- The `verify` skill passed in this session; if not, run it first.
- UI changed and `<docs>/demo/steps.md` is missing or older than the last code change? Offer `/fledge:demo` first (one line: "No demo yet. Make one? It adds a storyboard GIF and verified steps to the PR."). The user can say no.
- Demo files must be in the commit you push (images are linked from it). Uncommitted ones count as uncommitted changes above.

## 2. Write the description
From the docs folder (`<f>_plan.md`, `<f>_tracker.md`, `<f>_debrief.html` if present; a ticket has only `demo/`) and `git log --oneline <base>..HEAD`:

```markdown
## What
<the plan's one-sentence goal>

## Tasks
- [x] #1 <title> - <one line from the tracker>

## Decisions
- <decision> - <why>

## Tests
<types and scenarios from the test plan>; `fvm flutter test`: <N passed>

## Demo
<storyboard.gif inline; then storyboard.png; each pairs/*.png; each golden/*.png captioned "From golden tests (not walked)"; flow-preview.gif + link to flow.mp4; or "None (no UI change)">

<details><summary>Verified steps</summary>

<the table and log line from demo/steps.md, as is>
</details>

## Review notes
<risky spots, follow-ups, what is out of scope>
```
Title: `feat(<f>): <goal in a few words>` (ticket: `fix(<scope>): ...` / `style(<scope>): ...`). Keep it short: link the plan instead of copying it.

**Images in a PR description need absolute URLs.** Relative paths (`docs/...png`) don't render there. Use the pushed commit:
`https://github.com/<owner>/<repo>/blob/<sha>/<path>?raw=true` (`<owner>/<repo>` from `gh repo view --json nameWithOwner -q .nameWithOwner`, `<sha>` from `git rev-parse HEAD` after the push). Pinned to the sha, links survive later pushes; private repos render for anyone with access. Markdown: `![Storyboard](<url>)`.
- GIF and PNG show inline. Video (`flow.mp4`) shows only as a link; GitHub plays video inline only when it's uploaded in the browser. Add under the link: "To play it inline, drag `flow.mp4` into this description on GitHub."
- Older `shots/*.png` (task screenshots) go in the Demo section too when there's no demo folder.

## 3. Ask, then publish
Show the title and description, and ask: "Push `feat/<f>` and open this PR?" (say `--draft` if asked). On yes:
1. `git push -u origin <branch>`
2. Fill the image URLs with the pushed sha, write the body to a temp file.
3. `gh pr create --base <base> --title "<title>" --body-file <temp file>` (`--draft` if asked)
4. Print the PR URL. If there is a video, remind the user they can drag `flow.mp4` in for an inline player.

Never force-push, never merge.
