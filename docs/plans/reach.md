# Plan: reach ladder for deep screens (fledge 0.10.0)

Status: built 2026-12-19 on top of the uncommitted 0.9.3, uncommitted; the manual test below hasn't been run. The user's three answers:
- Apps made with new-app open straight on a screen in debug builds with two flags: `START_ROUTE` (which screen) and `MOCK_SCENARIO` (which fake data set).
- Adapted apps get no new files: tests, a golden image and a recorded walk with a test account, otherwise "check by hand".
- Golden tests are pre-selected for screens the agent can't reach. The user can still drop them, because testing.md says "the user chooses the tests".

## The problem
verify step 5 and demo always start the app on home and tap down to the screen. A screen 3-5 taps deep, shown only for one kind of user or data, gets guessed taps and retries, and it can end with "checked" when it wasn't.

## The ladder
Decide once at planning how to reach each screen (`Reach:` line). At run time, try the levels in order. Each level gets one try, a failure moves down, and the agent never goes back up.
1. **Tests + golden** (always): widget tests open the screen in code with every data shape; a golden test saves a PNG. No device needed.
2. **Open on the screen** (new-app apps): `--dart-define=START_ROUTE=/orders/42 --dart-define=MOCK_SCENARIO=orders_many`. One launch, one element listing, one screenshot.
3. **Recorded walk**: taps by key, written in the plan, with a test account from the project's seed files. No exploring: the first missing key ends this level.
4. **Not reached**: report `UI: not reached (<why>)`, show the golden PNG if there is one, and list it at Gate B as "check by hand".

Guardrails: one try per level · no taps that aren't in the plan · every "checked" names its file (test output, a PNG, or `steps.md`).

## `Reach:` line formats (a UI task in `<f>_tasks.md`; a ticket in its state)
- `Reach: home`: the start screen, or one obvious tap from it.
- `Reach: open /orders/42 · data orders_many`: level 2.
- `Reach: walk Orders > first order · user premium (test/fixtures/users.json)`: level 3. It names the file, never the password.
- `Reach: tests only`: level 4 is planned, and golden is pre-selected.

## new-app templates
Apps made with new-app get these files, and `/fledge:doctor` syncs them into existing apps.

| File | Change |
|---|---|
| `lib/core/env/env.dart` | add `startRoute` and `mockScenario` (`String.fromEnvironment`); the doc comment says they're for debug + mock runs only |
| `lib/core/router/app_router.dart` | `initialLocation: startLocation(Env.startRoute)`. The pure function returns the flag only in `kDebugMode` and a non-empty path, otherwise `HomePage.path`. Release builds ignore it |
| `lib/core/network/mock_api_interceptor.dart` | with a scenario, read `assets/mock_api/<scenario>.<name>.json` first, then `<name>.json`. Same folder, because Flutter asset folders aren't recursive, so pubspec doesn't change |
| `test/core/network/mock_api_interceptor_test.dart` | scenario file wins; falls back to the default fixture |
| `test/core/router/start_location_test.dart` | new: debug + path → path; release or empty → home |
| `stacks/network/dio.md` | one line: scenarios, file naming, one per tested data shape |
| `stacks/router/go_router.md` | 2 lines: every screen opens from its path alone (path params load the data, `extra` is never the only source); an auth feature lets a mock scenario start signed in (debug + mock only) |
| `rules/testing.md` | Golden row: "plan-feature pre-selects it for screens the agent can't reach" |

## Skills
- **plan-feature**: new step 4b "Reach" between device and tests. One message lists each new or changed screen with a suggested `Reach:`; "ok" accepts. `open` is offered only when the app has `Env.startRoute` (grep), otherwise `walk` or `tests only`. Step 5 pre-selects golden for `tests only` screens. `templates/tasks.md` gets a `- Reach:` line for UI tasks.
- **verify** step 5: read the task's `Reach:` and run the ladder:
  - `open`: the run command plus the two flags.
  - `walk`: the taps exactly as written.
  - `tests only` or a failed level: not reached.
  - No `Reach:` and not on home: ask once (interactive), or report not reached (a subagent).
  - The checklist line names its file.
- **task-builder**: `ui: checked (<file>) | not reached (<why>) | skipped (<why>) | not possible in subagent`.
- **loop**: `not reached` is final (no retry). Gate B lists those screens as "check by hand: <screen> via <Reach>".
- **demo**: start the flow with the main flow's `Reach:` flags. Copy the golden PNGs of `tests only` screens to `demo/golden/`.
- **pr**: embed `demo/golden/*.png` with the caption "from golden tests (not walked)".
- **ticket**: for a deep UI bug or tweak, ask the `Reach:` once (one line) before `before.png`.
- **next-task**: no change (verify carries it).

## Docs
README: one line for the reach ladder. `plugin.json`: 0.10.0. This file: "Built differently" notes after the build.

## Checks
- A scratch Flutter package in the session scratchpad with the 3 changed template files and their tests: `analyze` and `test` pass. The new-app placeholder `{{PACKAGE}}` is replaced there.
- `loop_files_test.dart` still passes (untouched).
- Manual test (user, as the installed plugin): in an app made with new-app, plan a feature with one screen 3+ taps deep. Check the `Reach:` question, that verify opens straight on it, and that Gate B lists any not-reached screen. The fledge-lab folder is gone from disk, so this needs a fresh new-app app.

## Built differently from this plan
- `startLocation` lives in its own file, `core/router/start_location.dart`, with a `home` parameter, so its test needs no router or l10n. `app_router.dart` imports it.
- `MockApiInterceptor` takes `scenario` (default `Env.mockScenario`) for tests. A fixture that isn't a JSON object is now "bad JSON"; before, it was a 404.
- doctor: a template file the app lacks but a synced file imports (`start_location.dart`) is listed as "new, needed by" and copied with it. Without this, an older app's synced `app_router.dart` wouldn't build.
- The loop state file gets a "Check by hand" section, which Gate B lists.
- Scratch check: the 3 template files and their tests, with stubs for the unrelated imports, very_good_analysis, Flutter from the fvm global. 10 tests pass; analyze shows only constructor-style infos, which new-app's `dart fix --apply` handles.

- Mock is per screen and per launch (user, 2026-12-19): `· data <scenario>` or `· data default` is an optional suffix on `home`, `open` or `walk`, added only for API data whose endpoint isn't ready or whose state the dev backend can't show on demand. Static or local data and working endpoints get no `data` part. verify adds `--dart-define=USE_MOCK_API=true` (+ `MOCK_SCENARIO`) to that launch; the env file is never edited. The task that switches to the real endpoint drops `data default`.
- Precedence checked (Flutter 3.50.1): `--dart-define` beats the same key from `--dart-define-from-file` in either order, other file keys kept; seen in `flutter test` and in a compiled `flutter build web` (dead-branch marker). So no extra flag.
- End-to-end probe (scratch app, real templates + real asset bundle, flags on the command line like verify): 7 launch modes pass: plain dev, data default, scenario (flag before and after the file), open + scenario, open with no mock, staging + mock flag (no mock: `dio_client` gates on development), bad `START_ROUTE`. Template unit tests: 10 pass.
- Found by the probe: Git Bash on Windows rewrites `START_ROUTE=/orders/42` into `C:/Program Files/Git/orders/42`, so the app opens home. verify now says to prefix `MSYS_NO_PATHCONV=1`.
- Real app run (2026-12-19): `fledge-lab/reach_lab`, made with new-app's steps (Very Good CLI, web, material_ui + marionette_material 1.0.0), orders list/details + static About. `flutter run -d chrome` with verify's flags, driven by the Marionette CLI (`.lab/scenario.sh`, `.lab/matrix.sh`). All as expected: open + scenario (details "Big order 42"), scenario list (5 tiles), `orders_empty` (EmptyView), `orders_error` (500 → server error view), scenario fallback (details from the default fixture), About with no mock, `/orders` with no mock (real backend unreachable → network error: proves mock stays off), bad route (error page), walk by keys, walk with a missing key (stops, not reached), Git Bash without `MSYS_NO_PATHCONV` (opens home instead of About; with it, About).
- Web gotcha: the debug service URI prints before the app has loaded; poll `get-interactive-elements` until it answers instead of a fixed sleep.
- Web gotcha, found after the id fallback: about half the walks lost a tap (Marionette said "Tapped", nothing happened, still nothing after 15 s). Cause: each run opens a new Chrome window behind others and Chrome throttles it. With `--web-browser-flag=--disable-backgrounding-occluded-windows` (+ `--disable-renderer-backgrounding`, `--disable-background-timer-throttling`): 6/6 walks passed with no retry. verify now adds the flags on Chrome, polls for each next target, and repeats the same tap once when the listing didn't change at all (rescued 4/5 runs on its own).
- `MSYS_NO_PATHCONV=0` still turns conversion off (any value does).
- Found: a detail endpoint needed one fixture per id (`get_orders_2.json`), so a walk into an id without its file showed a 404 "server error". Fixed on the user's OK: `MockApiInterceptor` falls back to `<method>_<path with number/UUID segments as id>.json` (`get_orders_id.json`). Order: scenario exact, scenario id, exact, id. 4 new template tests.
- Not run: an Android or iOS device, and the manual plan-feature → verify run as the installed plugin.

## Out of scope
A harness entrypoint (declined), integration tests, more than one device, Reach for adapted apps' own mock setups.
