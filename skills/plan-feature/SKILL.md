---
name: plan-feature
description: Plan a new feature from ticket info, developer context and test cases, with a round of questions (Quick, or Deep with every edge case plus UX, performance, security and observability suggestions; always ending with which test types to write), then split it into session-sized tasks. Writes three small files to docs/features/<feature>/ (plan, tasks, tracker). No code.
argument-hint: "<feature> [--deep] [ticket text, context, test cases]"
disable-model-invocation: true
---

# plan-feature

Plan the feature: `$ARGUMENTS`

The output is three short files, not a spec. Each later session reads only these files plus the code, so they must stand on their own.

**Any app.** Commands are written with `fvm`: drop it when the app has no `.fvmrc`. No `.claude/rules/` (skills-only mode, or an app fledge didn't set up): follow the app's own code instead. Read 2-3 files of the same kind first and match their state handling, error handling, logging and tests.

## 1. Collect input
The user can give any of these, in the arguments or in the next message (text, pasted ticket, screenshots, links):
- **Ticket**: the requirement as written (Jira/Linear/GitHub text, acceptance criteria).
- **Developer context**: how they want it built, constraints, API docs or sample responses, designs, things to avoid.
- **Test cases**: specific scenarios they want covered.
- **Designs**: Figma links (frames), screenshots or sketches.

If only a feature name was given, ask once: "Paste the ticket, any developer context, and test cases you want covered (or say 'none')." Keep their words: the ticket's acceptance criteria and their test cases go into the files nearly verbatim.

## 2. Understand
- Read `CLAUDE.md`. If `docs/features/<feature>/` already exists, stop and ask: extend it, or start over?
- **Code map** (skip in a fresh app with no features yet; then `lib/core/` is the map): send the `Explore` subagent (thoroughness "medium") so the searching stays out of this session. Ask it for at most 15 lines, file paths only, no code:
  - files and folders this feature will touch or sit next to
  - the closest existing feature to copy patterns from (repository, state holder, view, tests)
  - shared pieces to reuse (`lib/core/` or the app's shared folders in `.claude/fledge.json`: widgets, network, storage)
  - gotchas it saw (odd patterns, missing pieces, TODOs in the area)
  Check one or two of its claims yourself. Wrong or vague? Re-run it with sharper questions instead of planning on it. The result goes into the plan's **Code map** section.
- **Figma links** (only the linked frames): follow the `figma-frames` skill. It caches each frame in `docs/design/<slug>.md` + `.png`. The plan's **Design** section lists those files per screen, so build sessions read them instead of calling Figma again.
- **API not ready?** Plan the first task against mock fixtures (`MockApiInterceptor` in fledge's Dio setup, a fake repository otherwise; `.claude/rules/network.md`), with a later task to switch to the real endpoint. That task also drops `· data default` from the `Reach:` lines of screens on that endpoint (scenarios for states the backend can't show stay).

## 3. Grill
**Mode.** `--deep` in the arguments → Deep (it is a flag, not part of the feature name). Otherwise the first question is the mode, with your pick from the ticket: **Quick** for small or clear tickets, **Deep** for new flows, money, auth or user data, or vague tickets. For example: "Mode: Quick (small, clear ticket). Reply ok, or deep."
- **Quick**: the rules below, about 8 questions.
- **Deep**: the rules below for the core questions (API, scope, data, forks), then follow `${CLAUDE_SKILL_DIR}/deep.md` (edge cases asked one by one, then suggestion pick lists). Read that file only in Deep mode.

Ask questions **one at a time** until every decision that changes the code is made. Rules:
- Each question comes with your recommended answer, so the user can reply "ok".
- Ask only what the ticket, context and code don't already answer. Don't ask about things the project rules already decide (state management, folders, packages).
- **Costliest first**: order by what breaks if the answer is wrong (API shape, scope, data model before UI details). Stop when the rest are cheap to change later; in Quick, about 8 questions is the usual limit. The user can say "go with your picks" at any time (in Deep this takes every remaining recommendation too).
- **Edge cases** (Quick; Deep asks them via `deep.md`): silently check loading/empty/error states, offline or slow network, pagination, auth expiry mid-flow, back navigation or app killed mid-flow, denied permissions, input validation, long text/localization/accessibility. Ask only about the ones that apply and aren't answered.
- **Real forks**: when two approaches are both valid, give 2 options with a one-line tradeoff each, then your pick.
- **Follow the answers**: an answer that opens new decisions gets follow-up questions.
- **"Don't know"**: don't block. Record it as an assumption (plan against mocks if it's API-related) and list it in step 8's checks.

Interview style adapted from Matt Pocock's `grill-me` skill.

## 4. Choose the device (always ask, one question)
Run `fvm dart "${CLAUDE_SKILL_DIR}/../../scripts/device.dart" check` from the app root (add `--want <run.prefer>` when `.claude/fledge.json` has one). It lists the app's platforms, what is connected, and the emulators it can boot. Ask in one line, with the platforms in the order to try them and your pick from what's there, for example: "Run on: android (Pixel_6_API_36, I'll boot it), then web. Connected now: Chrome. ok, or web / any?"
- Offer only the app's platforms (an android+ios app never runs on web unless the user adds web; say so if they ask).
- "any" = whatever is connected (phone, emulator, Chrome, then boot one).
- The answer becomes the plan's `Run on:` line, platforms only: `Run on: android, web` or `Run on: any`. Build sessions use it for every run; `/fledge:next-task <f> --on web` overrides it for one session.
- Nothing can run the app (`check` exit 1): show its options, write `Run on: any`, and add a risk line: "No device yet: UI checks will be skipped until one is set up."

## 4b. Reach each screen (one question; skip when no screen changes)
A screen deep in the app, or one that needs a certain user or data, can't be found by tapping around. Decide here how `verify` and `demo` get to each new or changed screen. One message with a suggested line per screen; "ok" accepts:
- `Reach: home`: the start screen, or one obvious tap from it.
- `Reach: open <path>`: debug runs open straight on the screen (`START_ROUTE`). Offer it only when `lib/core/env/env.dart` has `startRoute` (apps made with new-app; `/fledge:doctor` adds it to older ones).
- `Reach: walk <taps, by key or visible text> · user <who> (<seed file>)`: fixed taps from the start screen, with a test account from the project's seed or fixture files. Name the file, never the password. No such account: suggest `tests only`.
- `Reach: tests only`: no device check; the golden image is the screen's picture (step 5 pre-selects golden for it).

**Data: mock or not, per screen** (apps with `MockApiInterceptor`). Add `· data <scenario>` or `· data default` to a `home`, `open` or `walk` line only when the screen's data comes from the API through Dio and:
- the endpoint isn't ready yet (this plan's "API not ready"): `data default`, or a scenario when one data shape matters;
- or the endpoint exists but the dev backend can't show the state on demand (empty list, an error, a premium user): `data <scenario>` for that check.
No `data` part when the screen's data is static or local (constants, assets, settings, local storage) or comes from an endpoint that already works: that run uses the real dev backend. Mock is per launch (`verify` step 5); nobody edits `USE_MOCK_API` in the env file for it. A scenario needs `mockScenario` in `env.dart`. Scenario fixtures are `assets/mock_api/<scenario>.<fixture>.json` (`network.md`); the task that builds the screen adds the ones it names, and the default fixture for each endpoint the screen calls (one `get_orders_id.json` covers every order id).
For example: "Order details: `Reach: open /orders/42 · data orders_many` (orders API not ready). About page: `Reach: open /about` (static text, no mock). Refund dialog: `Reach: tests only` (needs a paid order the mock can't make yet). ok?" The lines go on the UI tasks in step 6.

## 5. Choose the tests (always ask, last question)
Ask which test types this feature gets. Let the user pick several, or none:
- **Unit**: repository and state logic (tools per `state.md` › Tests and `network.md` › Tests)
- **Widget**: screens render each state, taps call the state holder
- **Golden**: pixel snapshots of key screens (`alchemist`), light + dark
- **Integration**: full flow on a device (`integration_test`)

Recommend based on the feature (usually unit + widget; golden for screens that must not drift visually, and pre-selected for every `Reach: tests only` screen, which the user can still drop; integration only for critical flows like login or checkout). Then confirm the scenarios: the user's own test cases first, plus at most 3 you suggest, which they can drop.
Write only what was chosen. Never add test types or scenarios the user didn't pick.

## 6. Split into tasks
- 3 to 8 tasks (Deep: up to 10). Each one fits in one session and ends with something testable.
- Deep: picked suggestions become their own tasks after the core tasks, never mixed into them.
- Prefer vertical slices: the first task should be the thinnest path that works end to end where possible (for example: repository + state holder + bare screen for the happy path), then add edges.
- Each task lists **Done when** (checks a session can run), **Tests** (only the chosen types and the scenarios that belong to this task, or "none"), **Depends on** (task numbers or none), **Touches** (folders), and for UI tasks **Reach** (from step 4b).

## 7. Write the files
Create `docs/features/<feature>/` with, based on `${CLAUDE_SKILL_DIR}/templates/`:
- `<feature>_plan.md`: goal, source (ticket link/id), run on, scope in/out, decisions with one-line reasons, code map, API table, design (if any), test plan, risks, later (Deep only: suggestions not picked).
- `<feature>_tasks.md`: the numbered tasks.
- `<feature>_tracker.md`: one table row per task, all `todo`.

Keep the plan under ~40 lines (Deep: ~55) and each task under ~6 lines. Use `<feature>` in snake_case for file names.

## 8. Confirm
1. Show the task list (number, title, tests, depends on), then **"Check these before approving"**: the 2-3 riskiest assumptions or decisions in the plan, one line each: what we assumed, and what breaks if it's wrong (for example: "API returns the user in the login response; if not, task #2 needs an extra `/me` call"). A wrong plan line costs far more than a wrong code line, so this is where your review matters most. Then ask: "Approve the plan?"
2. On approval: create branch `feat/<feature>` from the current branch (if git is set up). **Don't commit**: the plan files stay uncommitted for review. Suggest the message `docs(<feature>): plan feature` and commit only if the user asks.
3. End with: "Next: start a new session and run `/fledge:next-task <feature>`."
