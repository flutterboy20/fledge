---
name: debug
description: Find the root cause of a Flutter bug, failing test, crash, layout overflow, or unexpected behavior before changing any code. Use whenever something doesn't work as expected, before proposing a fix.
argument-hint: "[what's wrong]"
---

# debug

Problem: `$ARGUMENTS`

**No fix without a root cause.** A fix that makes the symptom go away without explaining it is a guess. Adapted from obra/superpowers `systematic-debugging`.

**Any app.** Commands are written with `fvm`: drop it when the app has no `.fvmrc`. No `.claude/rules/` (skills-only mode, or an app fledge didn't set up): follow the app's own code instead. Read 2-3 files of the same kind first and match their state handling, error handling, logging and tests.

## 1. Investigate
- Read the whole error: message, stack trace, first frame in `lib/`. Note the exact text.
- Reproduce it reliably:
  - Test failure: run that single test: `fvm flutter test <file> --plain-name "<test name>"`.
  - App behavior: drive the flow with the **marionette** tools, then read `get_logs`. Dart MCP: `get_runtime_errors` for runtime errors; `widget_inspector` `getWidgetTree` only with `summaryOnly: true` (the full tree is huge).
  - Looks wrong against a design (figma.com link or `docs/design/`): follow the `figma-frames` skill and compare a Design | Built pair.
- Check recent changes: `git diff`, `git log --oneline -10` on the files involved.
- Trace the data through the layers: view → state holder (cubit, notifier, view model, controller: which state was set?) → repository (what result came back?) → HTTP client (request/response). Find where it first goes wrong. The app's stack: `.claude/fledge.json`.

## 2. Compare
Find similar code that works (another feature, another screen, the template in `lib/core/`). List every difference, however small. Common Flutter causes worth checking:
- state not emitted, or equal to the previous state (missing freezed field / `==`, stale generated file: rerun build_runner)
- state set after the holder was closed or disposed, missing `await`, `BuildContext` used across an async gap
- widget not rebuilding: listening to the wrong holder, a wrong `buildWhen` / `select`, `read` used where `watch` was needed, a missing `notifyListeners()` or `.obs`
- unbounded constraints (`Column` inside `ListView`, `Expanded` outside a flex)
- route path, guard or redirect mismatch in the router
- JSON key mismatch between the API and `@JsonKey`

## 3. Test one hypothesis at a time
- Write it down: "X fails because Y."
- Make the smallest change, or instrument the suspect code to prove or disprove it: `appLog('[DEBUG Class.method] ...')` with the values involved, and a temporary `try { ... } catch (e, s) { appLog('[DEBUG Class.method] failed', error: e, stackTrace: s); rethrow; }` around code that may throw. Mark every temporary line with `[DEBUG` so it's easy to find. One variable at a time.
- Wrong? Revert that change before trying the next hypothesis.

## 4. Fix
1. Write a test that reproduces the bug and fails (skip only if the user said no tests for this work).
2. Fix the cause, in one place. If the bug was an unhandled error, the fix includes a real catch at that boundary that logs and reports (`.claude/rules/errors.md`, or the app's own logging and crash reporting), not just a guard against the symptom.
3. Remove every temporary `[DEBUG` log and try/catch (`grep -rn "\[DEBUG" lib`). Keep the permanent logs and catches the rules ask for.
4. Run the test, then the `verify` skill.

**Three fixes failed?** Stop. The problem is likely in the design, not the code. Explain what you tried and what you learned, and ask the user how to proceed.

## Report
Three lines: root cause, the fix, and how it was verified. Then: "Left uncommitted for your review. Suggested: `fix(<scope>): <what>`". Don't commit.
