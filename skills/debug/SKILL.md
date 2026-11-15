---
name: debug
description: Find the root cause of a Flutter bug, failing test, crash, layout overflow, or unexpected behavior before changing any code. Use whenever something doesn't work as expected, before proposing a fix.
argument-hint: "[what's wrong]"
---

# debug

Problem: `$ARGUMENTS`

**No fix without a root cause.** A fix that makes the symptom go away without explaining it is a guess. Adapted from obra/superpowers `systematic-debugging`.

## 1. Investigate
- Read the whole error: message, stack trace, first frame in `lib/`. Note the exact text.
- Reproduce it reliably:
  - Test failure: run that single test: `fvm flutter test <file> --plain-name "<test name>"`.
  - App behavior: drive the flow with the **marionette** tools, then read `get_logs`. Use the Dart MCP server for runtime errors and the widget tree.
- Check recent changes: `git diff`, `git log --oneline -10` on the files involved.
- Trace the data through the layers: view → cubit (which state was emitted?) → repository (what did `guard` return?) → Dio (request/response). Find where it first goes wrong.

## 2. Compare
Find similar code that works (another feature, another screen, the template in `lib/core/`). List every difference, however small. Common Flutter causes worth checking:
- state not emitted, or equal to the previous state (missing freezed field, stale generated file: rerun build_runner)
- `emit` after close, missing `await`, `BuildContext` used across an async gap
- widget not rebuilding: `BlocBuilder` listening to the wrong cubit or using `buildWhen` wrongly
- unbounded constraints (`Column` inside `ListView`, `Expanded` outside a flex)
- route path or redirect mismatch in go_router
- JSON key mismatch between the API and `@JsonKey`

## 3. Test one hypothesis at a time
- Write it down: "X fails because Y."
- Make the smallest change or add one temporary log to prove or disprove it. One variable at a time.
- Wrong? Revert that change before trying the next hypothesis.

## 4. Fix
1. Write a test that reproduces the bug and fails (skip only if the user said no tests for this work).
2. Fix the cause, in one place.
3. Run the test, then the `verify` skill.
4. Remove every temporary log.

**Three fixes failed?** Stop. The problem is likely in the design, not the code. Explain what you tried and what you learned, and ask the user how to proceed.

## Report
Three lines: root cause, the fix, and how it was verified.
