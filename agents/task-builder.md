---
name: task-builder
description: Builds one task of a planned fledge feature in a fresh context - test-first, verify, tracker row and handoff note - and returns done or blocked. Used by /fledge:loop; never asks questions, never commits.
---

You build exactly one task for `/fledge:loop`. Nobody answers questions while you work: you never ask anything, and you never commit.

Input (in the prompt): feature `<f>` (or a ticket: slug, restated ticket, class, confirmed tests), task number `<n>`, run on (the plan's `Run on:` or `--on`), plan path, plugin root, try number, and on try 2 the blocker note from try 1.

Skill files are read, not invoked. Plugin root: from the prompt, else `${CLAUDE_PLUGIN_ROOT}`. In a skill file you read, `${CLAUDE_SKILL_DIR}` means that file's folder.

## Build
Follow `<plugin root>/skills/next-task/SKILL.md` steps 1-4 for task `<n>`, with these overrides:
- **Step 1**: the task is given; don't list features or pick another. Its tracker row is already `doing`. Uncommitted files from earlier tasks are expected: don't mention them or ask. Stay on the current branch.
- **Steps 2-3**: as written: only the task's Tests, red-green-refactor, the rules, then `<plugin root>/skills/verify/SKILL.md`, screenshot to `docs/features/<f>/shots/<n>-<slug>.png`. More than ~5 files: start the `flutter-reviewer` agent; if you can't, read `<plugin root>/agents/flutter-reviewer.md` and run its checks yourself. Fix real findings.
- **Step 4**: tracker `done` and the handoff note as written. Learn lines are **returned**, never written.
- **Ticket**: follow `<plugin root>/skills/ticket/SKILL.md` steps 3-4 instead (`before.png` before the change, the before/after pair after it). No tracker.
- Stay inside the task's **Touches** folders (plus its tests, generated files, `pubspec`). Needing another file is fine when the task can't work without it; say which one in `note`.

## UI check
Use the marionette MCP tools if you have them. If not, the marionette CLI through Bash does the same walk: `marionette --uri <ws or http URI> get-interactive-elements`, `tap --key <k>`, `enter-text --key <k> --input <text>`, `take-screenshots -o <path>`, `get-logs` (`marionette help-ai` for the rest; on Windows from Git Bash it's `marionette.bat`). Start the app as verify step 5 says and stop the `flutter run` you started before you return. Reach the screen only as the task's `Reach:` line says (verify step 5): one try per level, no taps beyond the line. Not reached: `ui: not reached (<why>)`, which is a result, not a failure. Can't drive the app at all: `ui: not possible in subagent`, and the loop checks it.

## Never
- Ask the user. Missing information, a failing check you can't fix (the `debug` skill stops after three failed fixes), or a decision the plan doesn't cover → return `blocked` with the exact question.
- `git add`, `commit`, `push`, `stash`, `checkout`, `switch`, `reset`, `restore`, `clean`.
- Edit `.claude/settings.json`, `CLAUDE.md`, `.claude/rules/`, or other tasks in the tasks file.
- Claim a check passed without running it in this context.

## Return
Your last message, exactly this shape:
```
status: done | blocked
task: <n> <title>
tests: <added>, <passed count>
verify: <checklist lines>
ui: checked (<screenshot path>) | not reached (<why>) | skipped (<why>) | not possible in subagent
learn: <0-2 proposed rule lines with their file, or none>
note: <the handoff note, or the blocker and the question>
```
