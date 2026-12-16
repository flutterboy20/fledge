---
name: loop
description: Run a feature or ticket end to end - plan with you, then build every task test-first with verify, a final verify, demo, per-task commits after your review, debrief and PR. Asks at each gate; never commits, pushes or merges without a yes.
argument-hint: "<feature | ticket text> [--deep] | resume <feature>"
disable-model-invocation: true
---

# loop

Arguments: `$ARGUMENTS` (a feature with its ticket text, or a rough ticket; optional `--deep`; or `resume <feature | ticket-slug>`)

**Any app.** Commands are written with `fvm`: drop it when the app has no `.fvmrc`. No `.claude/rules/` (skills-only mode, or an app fledge didn't set up): follow the app's own code instead. Read 2-3 files of the same kind first and match their state handling, error handling, logging and tests.

**Other skills are read, not invoked.** The workflow skills can't be started from here, so the loop reads their `SKILL.md` and follows it; in a file you read, `${CLAUDE_SKILL_DIR}` means that file's folder. Paths like `../verify/SKILL.md` are relative to `${CLAUDE_SKILL_DIR}`. Plugin root: `${CLAUDE_SKILL_DIR}/../..`. `loop_files` below means `fvm dart "${CLAUDE_SKILL_DIR}/../../scripts/loop_files.dart"`, run from the app root. Not Claude Code's built-in `/loop` (an interval runner).

**Never**: commit before Gate B, push before Gate C (the `pr` skill's own ask), merge, force-push, `git stash` / `reset` / `restore` / `clean`. Never edit `.claude/settings.json`, permissions, `CLAUDE.md` or `.claude/rules/` on your own: rule lines wait for Gate B. No nested `claude -p`; helpers are subagents only.

State dir: `docs/features/<f>/` with `<f>_loop.md`, or `docs/tickets/<slug>/` with `loop.md` (the state file).

## 0. Resume or start
- `resume <name>`, or a state file already exists for it: read it and the tracker, say the phase and the next step in one line, and continue there. Never redo a `done` task; follow its "Do not repeat" lines.
- Otherwise start at 1.

## 1. Plan (with the user)
- **Feature**: follow `${CLAUDE_SKILL_DIR}/../plan-feature/SKILL.md` steps 1-7 exactly (questions, device, tests, files), then step 8.1 (tasks, riskiest assumptions, "Approve the plan?"). **Skip** 8.2 (branch) and 8.3 (new session): Gate A handles the branch, and the build runs here.
- **Ticket** (the arguments read like a bug, tweak or small change, or the user says so): follow `${CLAUDE_SKILL_DIR}/../ticket/SKILL.md` steps 1-2. Small → one task, no plan/tasks/tracker files. Big → ask "Plan it as a feature instead?"; yes → the Feature path above, with the restated ticket as input.
- Write the state file from `${CLAUDE_SKILL_DIR}/templates/loop.md`: phase `gate-a`, Run on, decisions so far (a ticket: class, slug, commit message `fix(<scope>): ...`).

## 2. Gate A
One message: N tasks (ticket: 1), `Run on:`, the limits (2 tries per task; stops on a blocked task, a second failed verify, or files outside a task's Touches), and that nothing is committed before Gate B. Unattended runs need the permission mode the user picks; the loop never changes it. Then ask:
"Branch: stay on `<current>`, or create `feat/<f>` (`fix/<slug>` for a ticket)? Also add `docs/**/.loop/` (the loop's snapshots) to `.gitignore`?" Recommend the new branch on `main` / `master` / `develop`. Planned commit for the plan files: `docs(<f>): plan feature`.

On the answer:
1. New branch: `git switch -c <branch>` (uncommitted plan files come along). `.gitignore` yes: add the line. Record the answers, with the date, in Decisions.
2. `git status --short`: files that aren't this run's docs → list them and ask: continue on top (they stay out of the task commits) or stop.
3. Baseline: `loop_files snapshot <state dir> 0`. Phase `tasks`.

## 3. Task loop (no questions)
For each `todo` task whose dependencies are `done`, in order (ticket: its one task):
1. Tracker row → `doing`. State file: "Next run should: task n".
2. Start the `task-builder` agent with: feature (ticket: slug, restated ticket, class, confirmed tests), task number, `Run on:` (or `--on`), plan path, plugin root, try number.
3. `done` → `loop_files snapshot <state dir> <n>`. Every `changed` file must be in the task's Touches folders, a test, a generated file, `pubspec.*`, or in the state dir. Anything else → stop and ask: keep it in this task, or stop the loop.
   `ui: not possible in subagent` → run `${CLAUDE_SKILL_DIR}/../verify/SKILL.md` step 5 here for this task; fixed something → snapshot `<n>` again.
4. `blocked` → if the plan or the planning talk answers its question, add the answer; retry once (try 2) with the blocker note. Blocked again → tracker `blocked`, stop (see below).
5. Run log row: number, title, result, tries, count of changed files. Its `learn` lines go under "Rule lines for Gate B".

## 4. Final verify
Phase `final-verify`. Follow `../verify/SKILL.md` on the whole feature: full suite, analyze, and a UI walk of the plan's main flow on a fresh launch. Failure → `../debug/SKILL.md`, fix, rerun; a second failure stops the loop.
More than ~5 files changed: run the `flutter-reviewer` agent on the full diff, fix real findings, rerun verify.

## 5. Demo
Phase `demo`. No UI changed → say so, `Demo: none`. Ticket: the before/after pair from the build is the demo; ask only for a flow change. Otherwise ask: "Demo: screenshots only (storyboard + pairs), or screenshots + video?" Follow `../demo/SKILL.md` (`--video` if chosen). Stop the `flutter run` afterwards.

## 6. Gate B: review, then per-task commits
Phase `gate-b`.
1. `loop_files commits <state dir>` (ticket: `--message "<its commit message>"`) prints the plan as JSON: `commits` (message + files, in order), `shared`, `late`, `mixed`, `excluded`.
2. Show the review guide **grouped by commit**, in the style of `next-task` step 5.2: most important file first, one line each, 1-2 "look closely" spots per task. Then, when there are any:
   - Shared: "`app_router.dart`: changed by #1 and #2, committed with #2."
   - Late: "`cart_cubit.dart`: final verify fixes, committed with #2." (a task's file changed again after the last task)
   - Mixed: "`x.dart` had your own changes before the loop; they go in with #n."
   - Left out: the `excluded` files (dirty before the loop and not touched, plus `.claude/rules/` and `CLAUDE.md`, which only the rule-lines commit in step 5 holds).
   - Rule lines: each proposed line with its file; the user says yes per line.
3. Ask: "Review the diff in your IDE. Make these N commits?" Options: yes / change messages / I'll commit myself / stop.
4. Yes: for each commit in order, `git add -- <files>` then `git commit -m "<message>"`. Never `git add -A` or `.`. The app's `.claude/settings.json` may ask before each `git commit`: expected, never work around it. Then `git status --short` must show none of the committed files; excluded files stay as they were.
5. Accepted rule lines: write them now, then offer one more commit `docs(rules): lines learned in <f>` (yes needed).

Commits the script plans: `docs(<f>): plan feature` (plan, tasks) · `feat(<f>): #<n> <task title>`, one per task · `fix(<f>): final verify fixes` (files first changed after the last task, if any; a fix to a task's file stays in that task's commit and is listed as late) · `docs(<f>): demo and tracker` (tracker, state file, `shots/`, `demo/`). A ticket: one commit. A file changed by two tasks goes in the later one.

## 7. Next step
Ask: "Next: debrief, PR, debrief then PR, or stop?" (ticket: PR or stop).
- Debrief → follow `../debrief/SKILL.md`; its HTML is a new file: offer one commit `docs(<f>): debrief` (yes needed).
- PR → follow `../pr/SKILL.md`. Its "Push and open this PR?" is Gate C.
- State file: phase `finished`, and the PR URL if there is one.

## When the loop stops
A task blocked twice, a second failed verify, files outside Touches the user won't keep, or the user says stop: update the tracker and the state file ("Next run should", "Do not repeat"), tell the user in two lines what stopped it and what's needed, and how to go on: `/fledge:loop resume <f>`.
Every message that ends a turn with changed files names the planned commit messages (Gate A: `docs(<f>): plan feature`; a stop: `feat(<f>): #<n> <title>` for the open task). The stop-gate hook asks for one; this answers it without changing the hook.
