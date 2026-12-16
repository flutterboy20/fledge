---
name: debrief
description: Create a one-page visual HTML debrief of a finished feature - goal, how tasks were split, what each delivered, key decisions, architecture and main-flow Mermaid diagrams, screenshots. High level, no code dumps.
argument-hint: "<feature>"
disable-model-invocation: true
---

# debrief

Feature: `$ARGUMENTS` (if empty, list features under `docs/features/` and ask).

## 1. Gather (read, don't guess)
- `docs/features/<f>/<f>_plan.md`, `<f>_tasks.md`, `<f>_tracker.md`
- Base: the branch `feat/<f>` started from (usually `main`; `git merge-base HEAD main`). The user commits by hand, so don't rely on commit messages.
- Commits: `git log --oneline <base>..HEAD`; files changed: `git diff --stat <base>` (includes uncommitted work) plus untracked files from `git status --short`
- Tests added: count `test(`, `testWidgets(`, `blocTest(` in the changed and untracked test files
- Screenshots in `docs/features/<f>/shots/`
- Skim the feature's code only enough to draw the architecture correctly

If tasks are still `todo`/`doing`, say so and ask whether to debrief anyway (status then shows "in progress").

## 2. Write `docs/features/<f>/<f>_debrief.html`
Start from `${CLAUDE_SKILL_DIR}/templates/debrief.html` and fill every `{{...}}`:

| Placeholder | Content |
|---|---|
| `FEATURE`, `FEATURE_TITLE` | snake name; human title |
| `GOAL` | the plan's one-sentence goal |
| `DATE`, `BRANCH`, `STATUS` | today, current branch, "Complete" or "In progress" |
| `STATS` | 4 `<div class="stat"><b>N</b><span>label</span></div>`: tasks, commits, tests added, files changed |
| `TASK_FLOW_MERMAID` | `flowchart LR` of tasks with their dependencies; done tasks get `:::done` with a `classDef done`; number labels `#1 Title`, never `1. Title` |
| `TASKS` | `<li><span class="n">1</span><div><b>Title</b><small>one line: what it delivered</small></div></li>` |
| `DECISIONS` | 3-6 `<li><b>Decision</b> - why</li>` from the plan and tracker notes |
| `ARCH_MERMAID` | `flowchart LR` (keeps it short) of the real classes: View → state holder (Cubit, Notifier, ViewModel, Controller) → Repository → HTTP client → API, plus storage/router if used |
| `SEQUENCE_MERMAID` | `sequenceDiagram` of the main user flow, 6-12 steps |
| `SHOTS` | `<figure><img src="shots/x.png" alt="..."><figcaption>...</figcaption></figure>`; if none, `<p>No screenshots captured.</p>` |
| `NOTES` | 2-4 points for a future reader: limits, follow-ups, gotchas |

Rules: plain words, one line per item. Escape `<`, `>` and `&` in text. Mermaid labels with parentheses or slashes go in quotes: `A["LoginCubit (Cubit)"]`. Never start a label with `1. ` (number, dot, space): Mermaid 11 reads it as a markdown list and draws "Unsupported markdown: list". Write `T1["#1 Login screen"]`.

## 3. Finish
- Open the file in the browser (`start "" <path>` on Windows, `open` on macOS).
- Don't commit. Suggest `docs(<f>): debrief` and commit only if the user asks.
- Tell the user the path, and suggest opening a PR for `feat/<f>` if one doesn't exist.
