---
name: plan-feature
description: Plan a new feature from ticket info, developer context and test cases, with a short round of questions (including which test types to write), then split it into session-sized tasks. Writes three small files to docs/features/<feature>/ (plan, tasks, tracker). No code.
argument-hint: "<feature> [ticket text, context, test cases]"
disable-model-invocation: true
---

# plan-feature

Plan the feature: `$ARGUMENTS`

The output is three short files, not a spec. Each later session reads only these files plus the code, so they must stand on their own.

## 1. Collect input
The user can give any of these, in the arguments or in the next message (text, pasted ticket, screenshots, links):
- **Ticket**: the requirement as written (Jira/Linear/GitHub text, acceptance criteria).
- **Developer context**: how they want it built, constraints, API docs or sample responses, designs, things to avoid.
- **Test cases**: specific scenarios they want covered.

If only a feature name was given, ask once: "Paste the ticket, any developer context, and test cases you want covered (or say 'none')." Keep their words: the ticket's acceptance criteria and their test cases go into the files nearly verbatim.

## 2. Understand
- Read `CLAUDE.md` and skim the code the feature will touch (existing features, `lib/core/`).
- If `docs/features/<feature>/` already exists, stop and ask: extend it, or start over?

## 3. Grill (short)
Ask questions **one at a time** until every decision that changes the code is made. Rules:
- Each question comes with your recommended answer, so the user can reply "ok".
- Ask only what the ticket, context and code don't already answer: scope, behavior, edge cases, API shape, what's out of scope.
- Stop at about 8 questions. The user can say "go with your picks" at any time.
- Don't ask about things the project rules already decide (state management, folders, packages).

Interview style adapted from Matt Pocock's `grill-me` skill.

## 4. Choose the tests (always ask, last question)
Ask which test types this feature gets. Let the user pick several, or none:
- **Unit**: repository and cubit/bloc logic (`mocktail`, `bloc_test`)
- **Widget**: screens render each state, taps call the cubit
- **Golden**: pixel snapshots of key screens (`alchemist`), light + dark
- **Integration**: full flow on a device (`integration_test`)

Recommend based on the feature (usually unit + widget; golden only for screens that must not drift visually; integration only for critical flows like login or checkout). Then confirm the scenarios: the user's own test cases first, plus at most 3 you suggest, which they can drop.
Write only what was chosen. Never add test types or scenarios the user didn't pick.

## 5. Split into tasks
- 3 to 8 tasks. Each one fits in one session and ends with something testable.
- Prefer vertical slices: the first task should be the thinnest path that works end to end where possible (for example: repository + cubit + bare screen for the happy path), then add edges.
- Each task lists **Done when** (checks a session can run), **Tests** (only the chosen types and the scenarios that belong to this task, or "none"), **Depends on** (task numbers or none), **Touches** (folders).

## 6. Write the files
Create `docs/features/<feature>/` with, based on `${CLAUDE_SKILL_DIR}/templates/`:
- `<feature>_plan.md`: goal, source (ticket link/id), scope in/out, decisions with one-line reasons, API table, test plan, risks.
- `<feature>_tasks.md`: the numbered tasks.
- `<feature>_tracker.md`: one table row per task, all `todo`.

Keep the plan under ~40 lines and each task under ~6 lines. Use `<feature>` in snake_case for file names.

## 7. Confirm and commit
1. Show the task list (number, title, tests, depends on) and ask: "Approve the plan?"
2. On approval: create branch `feat/<feature>` from the current branch (if git is set up), then `git add docs/features/<feature>` and commit `docs(<feature>): plan feature`.
3. End with: "Next: start a new session and run `/fledge:next-task <feature>`."
