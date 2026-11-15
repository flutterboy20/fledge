---
name: next-task
description: Build the next task of a planned feature in this session, test-first, then verify, update the tracker with a handoff note, and commit. One task per session.
argument-hint: "[feature] [task-number]"
disable-model-invocation: true
---

# next-task

Arguments: `$ARGUMENTS` (feature, optional task number)

## 1. Pick the task
- No feature given: list every `docs/features/*/*_tracker.md` that has `todo` rows (feature, done/total, next task) and ask which one.
- Read only that feature's three files: `<f>_plan.md` (decisions), `<f>_tasks.md`, `<f>_tracker.md` (notes left by earlier tasks).
- Task number given: use it. If its dependencies aren't `done`, say so and ask before continuing.
- Otherwise: the first `todo` task whose dependencies are all `done`.
- Say in one line which task you're doing and what "done when" means for it.
- Set its tracker status to `doing`. Stay on the `feat/<f>` branch if it exists.

## 2. Build it test-first
Write only the tests in the task's **Tests** line (types and scenarios chosen during planning). Don't add other test types or extra scenarios; if you think one is missing, mention it in the report instead.

For each listed scenario:
1. **Red**: write the failing test (patterns in `.claude/rules/testing.md`). Run it and see it fail for the right reason.
2. **Green**: write the least code that passes it.
3. **Refactor**: clean up while tests stay green.

`Tests: none`: build it, then check it with analyze and a run on a device.
Integration tests chosen and `integration_test` missing: add it with `fvm flutter pub add 'dev:integration_test:{"sdk":"flutter"}'`.

- Follow `.claude/rules/` and the existing code patterns. The plan's decisions win over your preferences.
- Freezed/JSON changed: `fvm dart run build_runner build -d`.
- Useful official skills when they fit: `flutter-add-widget-test`, `flutter-build-responsive-layout`, `flutter-fix-layout-issues`, `flutter-implement-json-serialization`.
- Stay inside the task. Work you discover that belongs elsewhere goes in the tracker note, not in this diff.

Test-first loop adapted from Matt Pocock's `tdd` skill.

## 3. Verify
Run the `verify` skill. For UI tasks, save a screenshot to `docs/features/<f>/shots/<n>-<slug>.png`. For larger tasks (more than ~5 files), also ask the `flutter-reviewer` agent to review the diff and fix what it finds.

## 4. Hand off
1. Tracker row: status `done`, and a **note for the next task** of at most two lines: file paths, contracts (`returns Result<User>`), gotchas. Write it for someone with no memory of this session.
2. A decision changed while building? Add one line to the plan's Decisions.
3. Blocked? Set `blocked`, write why in the note, stop, and tell the user.
4. **Learn** (only if it happened): the user corrected you in a way that applies beyond this task (a convention, a pattern, a mistake to avoid)? Propose it as one line for the matching `.claude/rules/*.md` file, or CLAUDE.md "Project notes" for app facts. Show the exact line and file, and add it only if the user says yes. At most 2 lines per session; skip silently when nothing general came up. (Adapted from ECC `continuous-learning`.)
5. Commit everything, tracker and any approved rule line included: `feat(<f>): #<n> <task title>`.

## 5. Report
Three lines: what was built, the tests added, and the next step:
- Tasks left: "Next: new session, `/fledge:next-task <f>` (task #m: <title>)."
- All done: "Feature complete. Run `/fledge:debrief <f>`."
