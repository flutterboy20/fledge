# Plan: `/fledge:loop` (fledge 0.9.0)

Status: built 2026-12-16 (uncommitted), manual test plan below not run yet. Written 2026-12-16 for a fresh build session.

## Spike 0 result (2026-12-16)
A general-purpose subagent, in `fledge-lab/fledge_demo` on Windows: `device.dart pick --want web` → Chrome (7 s); `fvm flutter run -d chrome -t lib/main_development.dart --dart-define-from-file=env/development.json` in the background → debug URI after ~73 s (both `ws://…/ws` and `http://…=/` work); `marionette --uri <uri> get-interactive-elements` listed the counter's text, title and FAB (by key); `take-screenshots -o <file>` saved a 15 KB PNG; stopping its background task ended every process it started.
- **Verdict: a subagent can do the verify UI walk through the marionette CLI**, so `task-builder` checks UI itself (`ui: checked`). The orchestrator fallback stays for `ui: not possible in subagent`.
- MCP lane not tested: the build session had no marionette MCP (fledge isn't installed there). Per Claude Code docs, an agent without a `tools:` line inherits every tool, MCP included, so `task-builder` has no `tools:` line.
- The subagent had the `Agent` tool, so `task-builder` can start `flutter-reviewer`; it falls back to reading the reviewer file and running its checks.
- Gotchas: from Git Bash the CLI is `marionette.bat` (a `.bat` on PATH); the CLI writes `.marionette/sessions/` under the current folder unless `--session-dir` is given (fledge apps gitignore it, and `loop_files.dart` skips it).

## Built differently from this plan
- Tests: `scripts/loop_files_test.dart`, plain Dart with no packages (the repo has no pubspec): `fvm dart scripts/loop_files_test.dart`.
- `loop_files.dart commits` also plans `fix(<f>): final verify fixes` for code first changed after the last task, prints `mixed` (dirty before the loop and changed by a task), and takes `--message` for a ticket's one commit.
- State file template has a "Rule lines for Gate B" section, so Learn lines survive a resume. Accepted lines are written after the commits, with one extra commit offered.
- A ticket's `task-builder` follows `ticket` steps 3-4 (before/after pair) instead of `next-task`.
- 0.9.3 (after the first real run): the demo type (none / screenshots + GIF / + video) is asked at Gate A, not after the final verify, so nothing waits for the user between Gate A and Gate B. Every stop and the finish end with one closing message (where it stands, fix first, next options, one question). `loop_files commits` prints `needs`: left-out files a commit imports.
Source idea: "How to Create Loops with Claude Code" (Youssef Hosni, Level Up Coding, June 2026): a loop = trigger, context, action, verification, state, decision; start read-heavy, gate every outward action, keep a state file, cap retries.

## What it is

One **skill** the user types, `/fledge:loop`, plus one helper **agent**, `task-builder`.

- `skills/loop/SKILL.md`: the orchestrator. It talks to the user at the gates and runs everything else in order.
- `agents/task-builder.md`: builds exactly one task in a fresh context (same idea as "one task per session" in `next-task`), never asks questions, returns `done` or `blocked`.
- `scripts/loop_files.dart`: deterministic bookkeeping of which files each task touched, so the per-task commits at the end don't depend on the model's memory.

Name note: Claude Code has a built-in `/loop` (interval runner). The plugin skill is namespaced `/fledge:loop`, so there's no clash; the README says the two are different.

## Hard rules (must hold everywhere in the loop)

1. **Isolated.** Only new files. No existing skill, agent, hook or template changes behaviour. The loop *reads* the other skills' `SKILL.md` files and follows them; it never edits them. (Workflow skills have `disable-model-invocation: true`, so they can't be called through the Skill tool. Reading the file is the way.)
2. **Never commits before Gate B, never pushes before Gate C, never merges, never force-pushes.**
3. **Never edits** `.claude/settings.json`, permission settings, `CLAUDE.md` or rules on its own. The `Learn` step from `next-task` becomes a list shown at Gate B (user says yes per line).
4. **Stops** on a blocked task, on a second failed verify, or when a task changes files outside its `Touches` folders. It says why and how to resume.
5. No nested `claude -p` (the auto-mode classifier blocked it in Nov 2026). Subagents only.

## Flow

```
You:    /fledge:loop <feature | ticket text> [--deep]
You:    planning questions            (plan-feature steps 1-6, or ticket steps 1-2)
Claude: writes plan/tasks/tracker + <f>_loop.md
GATE A: branch? (stay on current / new feat/<f>)  + go
Claude: for each todo task -> task-builder subagent: build test-first, verify, tracker row
        after each task -> loop_files.dart snapshot
Claude: final verify (whole feature)
You:    demo type? (screenshots only / screenshots + video)
Claude: demo
GATE B: review guide grouped by task -> yes -> one commit per task
You:    next? (debrief / PR / debrief then PR / stop)
GATE C: push + open PR?  (the pr skill's own ask)
```

## Files to add

| File | Size goal | Content |
|---|---|---|
| `skills/loop/SKILL.md` | ~110 lines | orchestrator, sections below |
| `skills/loop/templates/loop.md` | ~25 lines | state file template |
| `agents/task-builder.md` | ~45 lines | one-task builder |
| `scripts/loop_files.dart` | ~150 lines | `snapshot` and `commits` commands |
| `test/loop_files_test.dart` (or wherever the repo's script tests live; check `scripts/` and `hooks/` for existing tests first) | small | unit tests for the attribution logic |

Files to touch (docs only): `.claude-plugin/plugin.json` version `0.9.0`; README Commands table row + Feature files tree gets `<f>_loop.md`; INSTALL.md one line if anything needs installing (nothing should). Explainer update is a separate later step.

## `skills/loop/SKILL.md` sections

Frontmatter:
```yaml
name: loop
description: Run a feature or ticket end to end - plan with you, then build every task test-first with verify, a final verify, demo, per-task commits after your review, debrief and PR. Asks at each gate; never commits, pushes or merges without a yes.
argument-hint: "<feature | ticket text> [--deep] | resume <feature>"
disable-model-invocation: true
```

Keep the "Any app" paragraph the other skills use (drop `fvm` without `.fvmrc`; no `.claude/rules/` → follow the app's code).

### 0. Resume or start
- `docs/features/<f>/<f>_loop.md` or `docs/tickets/<slug>/loop.md` exists → read it, say the phase and next step in one line, continue from there. Never redo a `done` task.
- Otherwise start at 1.

### 1. Plan (interactive)
- **Feature**: follow `${CLAUDE_SKILL_DIR}/../plan-feature/SKILL.md` steps 1-7 exactly (questions, device, tests, files). Step 8.1 (show tasks + risky assumptions, "Approve the plan?") also runs. **Skip** 8.2 (branch) and 8.3 ("new session") — Gate A handles the branch.
- **Ticket** (argument reads like a ticket, or the user says so): follow `../ticket/SKILL.md` steps 1-2. Small → one task, no plan/tasks/tracker files; state file at `docs/tickets/<slug>/loop.md`. Big → ask to switch to the feature path.
- Write the state file from `templates/loop.md`.

### 2. Gate A
One message: task count, limits (2 tries per task, stop rules), device (`Run on:`), and that nothing gets committed until Gate B. Then ask:
"Branch: stay on `<current>`, or create `feat/<f>` (`fix/<slug>` for a ticket)?" Recommend new branch when the current one is `main`/`master`/`develop`.
Also say once: unattended runs need the user's chosen permission mode; the loop never changes it.
Record the answer in the state file. Then: `git status --short` — uncommitted files that aren't the plan files → list them and ask whether to continue on top (they'll be excluded from task commits) or stop.
Take the **baseline snapshot**: `fvm dart "${CLAUDE_SKILL_DIR}/../../scripts/loop_files.dart" snapshot <state dir> 0`.

### 3. Task loop (autonomous)
For each `todo` task whose dependencies are `done`, in order:
1. Tracker row → `doing`. State file: current task.
2. Spawn the `task-builder` agent with: feature, task number, `Run on:` (or `--on`), the plan path, and the try number.
3. Result `done` → `loop_files.dart snapshot <state dir> <n>`; check the files it lists are inside the task's `Touches` folders (plus tracker/docs/tests/generated files). Outside → stop and ask.
4. Result `blocked` → retry once with the blocker note added (try 2). Blocked again → tracker `blocked`, state file note, stop, tell the user what's blocked and `/fledge:loop resume <f>`.
5. Write the task's one-line result in the state file's run log.

If a subagent can't drive Marionette (see Spike below), the orchestrator runs `verify` step 5 itself right after step 3.

### 4. Final verify
Follow `../verify/SKILL.md` on the whole feature: full test suite, analyze, and a UI walk of the plan's main flow. Failure → `debug` skill, fix, rerun (counts as one try; a second failure stops the loop).
Then run the `flutter-reviewer` agent on the full diff when more than ~5 files changed; fix real findings, rerun verify.

### 5. Demo
Skip if no UI changed (say so). Otherwise ask: "Demo: screenshots only (storyboard + pairs), or screenshots + video?" Then follow `../demo/SKILL.md` with `--video` if chosen. Stop the `flutter run` afterwards.

### 6. Gate B: review, then per-task commits
1. `fvm dart ".../loop_files.dart" commits <state dir>` prints the commit plan (JSON): per commit, message + file list.
2. Show the review guide **grouped by commit** (same style as `next-task` step 5.2: most important file first, one line each, 1-2 "look closely" spots per task), the shared-file notes, and any `Learn` lines collected from the tasks.
3. Ask: "Review the diff in your IDE. Make these N commits?" Options: yes / change messages / I'll commit myself / stop.
4. On yes, for each commit in order: `git add -- <files>` then `git commit -m "<message>"`. Never `git add -A` or `.`. Then `git status --short` must show no remaining loop files (pre-existing unrelated files stay untouched).
   The app's `.claude/settings.json` may ask before each `git commit`: that prompt is expected; never work around it.

Commit plan from the script:
- `docs(<f>): plan feature` — plan, tasks files (feature path only)
- `feat(<f>): #<n> <task title>` — one per task (ticket: `fix(<scope>)` / `style(<scope>)` / `feat(<scope>)` from its class)
- `docs(<f>): demo and tracker` — tracker, state file, `shots/`, `demo/` (gitignored `flow.webm` excluded)

### 7. Next step
Ask: "Next: debrief, PR, debrief then PR, or stop?"
- debrief → follow `../debrief/SKILL.md`; its HTML is a new file → offer one extra commit `docs(<f>): debrief` (yes needed).
- PR → follow `../pr/SKILL.md` (its own "Push and open this PR?" is Gate C).
- Update the state file: phase `finished` + PR URL.

### Stop-gate hook
In full mode the Stop hook wants a suggested commit message whenever a turn changed files. Every gate message that ends a turn with changed files includes the planned commit messages (Gate A: `docs(<f>): plan feature`; mid-loop stops: the task message). That satisfies the hook without changing it.

## `agents/task-builder.md`

```yaml
name: task-builder
description: Builds one task of a planned fledge feature in a fresh context - test-first, verify, tracker row and handoff note - and returns done or blocked. Used by /fledge:loop; never asks questions, never commits.
tools: Read, Write, Edit, Grep, Glob, Bash
```
(Check whether listing `tools` hides the marionette MCP tools from the agent. If it does, leave `tools` out so it inherits everything.)

Body:
- Input: feature, task number, run-on, try number, optional blocker note.
- Follow `${CLAUDE_PLUGIN_ROOT}/skills/next-task/SKILL.md` steps 1-4 for that task, with these overrides:
  - Step 1: don't list features, don't ask about uncommitted changes from earlier tasks (expected in a loop), don't change branch.
  - Step 2-3: unchanged (test-first, rules, `verify`, reviewer for >5 files).
  - Step 4: tracker `done` + handoff note; Learn lines are **returned**, not written.
  - Never ask the user anything. Missing info → `blocked` with the exact question.
  - Never `git add`, `git commit`, `git stash`, `git checkout`, `git reset`.
- Return (last message, exact shape):
  ```
  status: done | blocked
  task: <n> <title>
  tests: <added, passed count>
  verify: <checklist lines>
  ui: checked | skipped (<why>) | not possible in subagent
  learn: <0-2 proposed rule lines, or none>
  note: <handoff note, or the blocker and the question>
  ```

## `scripts/loop_files.dart`

Plain Dart, no packages beyond `dart:io`/`dart:convert` (like `scripts/device.dart`). Run from the app root.

- `snapshot <state dir> <n>`: reads `git status --porcelain=v1 -z --untracked-files=all`, and for each path stores `git hash-object <path>` (or `deleted`). Writes `<state dir>/.loop/snap-<n>.json`. Prints the files that changed since snapshot `n-1` (new path, or different hash).
- `commits <state dir>`: walks snapshots 0..N. A file belongs to the **last** task whose snapshot changed it (shared files land in the later commit, as agreed). Files already dirty at snapshot 0 and never changed afterwards are excluded and listed as "not ours". Classifies docs files (plan/tasks → plan commit; tracker, state file, shots, demo → last docs commit). Prints JSON: `[{message, files[]}]` plus `shared: [{file, tasks[]}]` and `excluded: []`. Messages come from `<f>_tasks.md` titles.
- `.loop/` stays out of commits (add `docs/**/.loop/` to the app's `.gitignore` only with the user's OK at Gate A; otherwise the script excludes it itself).

Tests: a temp git repo per test; cover new file, edited file, file edited by two tasks, file dirty before the loop, deleted file, untracked folder.

## State file template (`skills/loop/templates/loop.md`)

```markdown
# {{Feature}} · loop

Phase: plan | gate-a | tasks | final-verify | demo | gate-b | finished
Branch: {{branch}}  ·  Run on: {{platforms}}  ·  Demo: {{screens | video | none}}
Limits: 2 tries per task · stop on blocked · stop on files outside Touches

## Next run should
{{one line}}

## Run log
| # | Task | Result | Tries | Files |
|---|---|---|---|---|

## Decisions
- {{gate answers, with date}}

## Do not repeat
- {{mistakes a resumed run must avoid}}
```
Keep it short: details live in the tracker and demo files.

## Build order (next session)

0. **Spike (30 min, before writing the skill):** in `fledge-lab/fledge_demo`, ask a general-purpose subagent to start the app (`scripts/device.dart pick`, `flutter run` in the background), connect Marionette, list elements, take one screenshot, stop the app. Result decides `ui: checked` in the agent vs the orchestrator fallback. Write the result at the top of this file.
1. `scripts/loop_files.dart` + tests (`fvm dart test`). Pure logic, easiest to get right first.
2. `skills/loop/templates/loop.md`.
3. `agents/task-builder.md`.
4. `skills/loop/SKILL.md`.
5. README row + tree, plugin.json 0.9.0.
6. Leave everything uncommitted; suggest `feat: fledge 0.9.0 - loop skill`.

## Manual test plan (user runs these as the installed plugin)

`claude plugin update` needs the version bump. Lab apps are in `C:\2. Work\Engineer\fledge-lab`.

1. **Feature, 2-3 tasks, fledge_demo (full mode):** Quick plan; Gate A new branch; watch both tasks run; final verify; demo screenshots only; Gate B → check `git log` shows plan + one commit per task + docs commit; pick "stop".
2. **Resume:** in test 1, interrupt during task 2 (Esc); run `/fledge:loop resume <f>`; it must not redo task 1.
3. **Blocked:** a task that can't pass (e.g. depends on a missing API with no mock); loop stops after try 2 with a clear message.
4. **Shared file:** a plan where tasks 1 and 2 both edit `app_router.dart`; Gate B shows it under task 2 with the shared note.
5. **Small ticket, plain_app (skills-only mode):** one task, `fix/<slug>` branch, before/after pair, one `fix(...)` commit.
6. **PR:** debrief then PR on a throwaway GitHub repo; check images render.
7. **Isolation check:** `/fledge:next-task`, `/fledge:ticket`, `/fledge:pr` behave exactly as in 0.8.0 (`git diff 238dc4c -- skills/next-task skills/ticket skills/pr skills/verify skills/demo` is empty).

## Open points to settle while building
- Whether `tools:` on the agent hides MCP tools (spike 0 answers it).
- Ticket path when the ticket is big: hand over to the feature path inside the same run (recommended) vs stop.
- Max tasks per run: none for now (plan-feature already caps 3-8, Deep 10).
