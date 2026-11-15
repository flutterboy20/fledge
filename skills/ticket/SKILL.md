---
name: ticket
description: Handle one small piece of work from a rough description (bug fix, design change, enhancement) following all project rules, without the feature tracker. Offers to switch to plan-feature when the work turns out big.
argument-hint: "<rough ticket text, or paste the ticket>"
disable-model-invocation: true
---

# ticket

Ticket: `$ARGUMENTS`

If the ticket text is empty, ask the user to paste it (text, screenshot, or both).

## 1. Understand
- Classify it: **bug**, **design**, or **enhancement**.
- Find the code involved. Read `CLAUDE.md` and the matching `.claude/rules/`.
- Restate the ticket in 2-3 lines: what changes, where, and how we'll know it's done.
- Propose the tests in one line, with a recommendation, for example: "Tests: unit regression test for the bug (also possible: widget, golden, integration, none)". Use any test cases the user gave. Write only what they confirm.
- Ask only what's missing and can't be found in the code. At most 3 questions, each with your recommended answer.

## 2. Size check
It's **big** if any is true: more than ~3 distinct steps, a new screen or route, a new API endpoint, or changes across several features.
If big, ask: "This is bigger than a ticket. Create tracker files with `/fledge:plan-feature`?" If yes, stop and hand over the restated ticket as the feature description. If no, continue.

## 3. Do it
- **Bug**: follow the `debug` skill: root cause before any fix. Reproduce first (UI bugs: drive the app with the marionette tools and capture a screenshot of the bug). With tests confirmed: a test that fails because of the bug, then fix the cause (not the symptom), then confirm it passes. Without: reproduce on a device, fix, show it fixed.
- **Design**: make the change following theme and l10n rules. If the screen already has a golden test, update it with `fvm flutter test --update-goldens --tags golden` and look at the new image.
- **Enhancement**: test-first (red, green, refactor) for the confirmed tests only.

Keep the diff surgical: touch only what the ticket needs.

## 4. Verify
Run the `verify` skill. For UI changes, take a screenshot and show it.

## 5. Wrap up
- Summary in 3 lines: cause (for bugs), what changed, how it was verified.
- **Learn** (only if it happened): the user corrected you in a way that applies beyond this ticket? Propose one line for the matching `.claude/rules/*.md` file (or CLAUDE.md "Project notes"), show it, and add it only if the user says yes. At most 2 lines; skip silently otherwise.
- Suggest a conventional commit message (`fix(scope): ...`, `feat(scope): ...`, `style(scope): ...`) and commit when the user agrees.
