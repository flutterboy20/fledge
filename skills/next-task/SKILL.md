---
name: next-task
description: Build the next task of a planned feature in this session, test-first, then verify and update the tracker with a handoff note. Leaves the changes uncommitted for review. One task per session.
argument-hint: "[feature] [task-number] [--on <platforms>]"
disable-model-invocation: true
---

# next-task

Arguments: `$ARGUMENTS` (feature, optional task number, optional `--on <platforms>`)

**Any app.** Commands are written with `fvm`: drop it when the app has no `.fvmrc`. No `.claude/rules/` (skills-only mode, or an app fledge didn't set up): follow the app's own code instead. Read 2-3 files of the same kind first and match their state handling, error handling, logging and tests.

## 1. Pick the task
- No feature given: list every `docs/features/*/*_tracker.md` that has `todo` rows (feature, done/total, next task) and ask which one.
- Read only that feature's three files: `<f>_plan.md` (decisions), `<f>_tasks.md`, `<f>_tracker.md` (notes left by earlier tasks).
- Start from the plan's **Code map** and the tracker notes: open those files directly instead of searching the codebase. Search only for what they don't cover.
- Task number given: use it. If its dependencies aren't `done`, say so and ask before continuing.
- Otherwise: the first `todo` task whose dependencies are all `done`.
- Device: the plan's `Run on:` line, unless the arguments have `--on <platforms>` (platforms such as `--on web` or `--on android`, or `--on any`: this session only, the plan stays as is). `verify` passes it to the device script as `--want`.
- Say in one line which task you're doing and what "done when" means for it.
- Set its tracker status to `doing`. Stay on the `feat/<f>` branch if it exists.
- Run `git status --short`. Uncommitted changes from an earlier task? Say which files, suggest that task's commit message, and ask: commit them first, or build on top? Don't commit unless the user says so.

## 2. Build it test-first
Write only the tests in the task's **Tests** line (types and scenarios chosen during planning). Don't add other test types or extra scenarios; if you think one is missing, mention it in the report instead.

For each listed scenario:
1. **Red**: write the failing test (patterns in `.claude/rules/testing.md`). Run it and see it fail for the right reason.
2. **Green**: write the least code that passes it.
3. **Refactor**: clean up while tests stay green.

`Tests: none`: build it, then check it with analyze and a run on a device.
Integration tests chosen and `integration_test` missing: add it with `fvm flutter pub add 'dev:integration_test:{"sdk":"flutter"}'`.

- Follow `.claude/rules/` and the existing code patterns. The plan's decisions win over your preferences.
- In particular: state read by wrapping the smallest subtree, not with locals in `build` (`state.md` › Reading state in the UI, for this app's state library); try/catch at failure-prone boundaries, debug logs in state-holder methods and repository calls, crash reports for unexpected failures, a state method that throws still ends in a failure state (`state.md` › Errors), no `!`/hard `as` in UI and state code, the safe network-image widget (`errors.md`). The app's stack and folder names: `.claude/fledge.json`.
- Freezed/JSON changed: `fvm dart run build_runner build -d`.
- UI from a design: build from the plan's **Design** lines and the `docs/design/<slug>.md` files they point to. A figma.com link that isn't cached yet (in the arguments, the task or the tracker): follow the `figma-frames` skill.
- Unsure about a package API? Follow `.claude/rules/packages.md` (look it up only on its triggers, cheapest source first).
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
5. **Don't commit.** Leave everything uncommitted (code, tests, tracker, rule lines) so the user can review the diff in their IDE. New files stay untracked; don't `git add` them either.

## 5. Report
1. Two lines: what was built, and the tests added.
2. **Review guide** for the user's diff review in the IDE:
   ```
   Review in this order:
   1. lib/features/auth/cubit/login_cubit.dart - core logic: submit() state sequence
   2. lib/features/auth/data/auth_repository.dart - API mapping, error handling
   3. lib/features/auth/view/login_view.dart - UI states
   Look closely at: <2-3 risky spots: a decision, an edge case, a workaround>
   Tests cover: <scenarios>  ·  Not covered: <what isn't, if anything>
   Also changed: <tracker, generated files, l10n, pubspec>
   ```
   All changed and untracked files from `git status --short`, most important first; one line each.
3. Next step:
- Commit: "Review the diff, then commit yourself or tell me to. Suggested message: `feat(<f>): #<n> <task title>`." Commit only when the user asks, with that message.
- Tasks left: "Next: new session, `/fledge:next-task <f>` (task #m: <title>)."
- All done: "Feature complete. Run `/fledge:debrief <f>`."
