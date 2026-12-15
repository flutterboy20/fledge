---
name: adapt
description: Fit fledge to an existing Flutter app - detect its state management, router, network client, DI, models and folders, confirm with the user, write the stack profile (.claude/fledge.json), then build .claude/rules, CLAUDE.md and the hook checks around that stack instead of fledge's defaults. Re-run after a migration. Never commits.
argument-hint: "[--check-only]"
disable-model-invocation: true
---

# adapt

Arguments: `$ARGUMENTS` (`--check-only`: detect and show the profile, change nothing).

Templates: `${CLAUDE_SKILL_DIR}/../new-app/templates/`. Read `stacks/README.md` and `stacks/profile.md` there first. Commands are written with `fvm`: drop it when the app has no `.fvmrc` (and none is pinned in step 2).

**The app's stack stays.** adapt never migrates code, never rewrites existing files to fledge's patterns, and never deletes a file it didn't create. It changes how fledge talks about the code, not the code.

## 0. Where
- Run in the app's root (the folder with the app's `pubspec.yaml`). A monorepo (`melos.yaml`, `packages/`, `apps/`): ask which app, and run once per app root.
- `.claude/fledge.json` already exists: this is a re-run. Detect again and show only what changed (old → new) in step 2.

## 1. Detect (read only)
Decide from what the code **uses**, not only what `pubspec.yaml` lists: a package can be listed and unused. Count imports per package across `lib/` (for example `grep -rhoE "^import 'package:[a-z_]+/" lib | sort | uniq -c | sort -rn`), then look at folders and 2-3 typical files.

| Area | Signals |
|---|---|
| state | `flutter_bloc`/`bloc` · `flutter_riverpod`/`hooks_riverpod`/`riverpod` (+ `riverpod_annotation` = codegen) · `provider` with `ChangeNotifier` · `get` (`GetxController`, `.obs`) · `mobx` · none of these: `setstate` |
| router | `go_router` · `auto_route` · `beamer` · `get` (`GetMaterialApp`, `Get.toNamed`) · otherwise `navigator` (`onGenerateRoute`, `Navigator.push`) |
| network | `dio` · `http` · `chopper` · `retrofit` · `graphql_flutter`/`ferry` · none |
| di | `get_it`/`injectable` · Riverpod providers · `provider` · GetX bindings · constructors only: `none` |
| models | `freezed` · `json_serializable` only · `built_value` · hand-written `fromJson` |
| layout | `lib/features/<f>/` or `lib/modules/<f>/` = feature-first; `lib/screens`, `lib/models`, `lib/services` side by side = layer-first |
| `dirs` | real folder names: state holders (`cubit`, `bloc`, `providers`, `notifiers`, `controllers`, `view_models`, `stores`), UI (`view`, `views`, `screens`, `pages`, `ui`); where the HTTP client is created, where `ThemeData` lives, where logging/crash code lives, where shared widgets live |
| `names` | the debug-log function the app uses (`appLog`, a `logger` instance, `debugPrint`); a single wrapper every crash-SDK call goes through (or `null`); a wrapper around `Image.network`/`CachedNetworkImage` (or `null`) |
| other | flavors (`lib/main_*.dart`, `productFlavors`, `--flavor` in launch configs), `.fvmrc`, `build_runner` in dev deps, lints package, test count and test tools (`bloc_test`, `mocktail`, `mockito`), crash SDK in pubspec |

Two state (or router) libraries both in real use: the app is mid-migration. Find which one recent code uses (`git log --since=6.months --name-only` on `lib/`, newest features) and propose it as the main value, the other as `legacy`.

## 2. Confirm (one message)
Show one table: area · detected · evidence (`flutter_riverpod: 42 imports`, `lib/features/*/providers/`) · confidence (high/low) · what fledge will use (pack name, or "written from your code" when no pack fits). Then ask, each with a default:
- Anything wrong? (one reply corrects any row)
- Mid-migration only: which one should **new** code use?
- Missing pieces fledge's rules rely on, only for those the app lacks: add fledge's debug-log + crash wrapper (`core/debug/`: `appLog`, `reportError`, breadcrumbs) and `AppNetworkImage`? (default: yes; they don't touch the app's stack)
- Let Claude drive the running app (Marionette binding in debug builds, needed by `verify` and `demo`)? (default: yes)
- Turn on fledge's hooks for this app? After each edit: format, codegen, analyze, rule check; before a turn ends: analyze + tests for the changed files and a commit-message reminder. (default: yes. No: `"mode": "skills"`; rules and CLAUDE.md are still written, the hooks stay off, and the user can switch later by editing `mode`)
- No `.fvmrc`, and `fvm --version` works (without fvm, skip this: the app uses plain `flutter`): which Flutter version to pin? (default: the fvm global from `fvm list`, if it satisfies the `flutter:` constraint under `sdks` in `pubspec.lock`; that constraint is a minimum, not the version. Otherwise the newest installed version that does. CI config or the README naming a version beats both)

`--check-only`: stop here.

## 3. Profile
Write `.claude/fledge.json` with every key from `stacks/profile.md` (re-run: update the changed keys only, keep `checksOff` and `mode`). `mode`: `full`, or `skills` if the user turned the hooks off in step 2. `names.report` / `names.networkImage` are `null` when the app has none and the user declined adding them.

## 4. Rules (`.claude/rules/`)
Keep every rule file the app already has that isn't one of fledge's. A file with a fledge name but no `fledge:pack` marker:
- fledge's own copy from before 0.5 (an app made with an older `new-app`: `state.md` starting "# State management" / "## Cubit by default", `network.md` starting "# Network (Dio"): replace it with the pack and re-add only the lines the app added (Learn-step lines, notes).
- the user's own file: merge, keeping all their lines, and say so.
1. `principles.md`, `packages.md`, `testing.md`, `errors.md`: copy from `templates/rules/`. In `errors.md` and `testing.md`, rename fledge's pieces to the app's own (`appLog` → `names.log`, `reportError` → `names.report`, `Result`/`AppFailure` → the app's result or failure type). Rules about a piece that is `null`: keep the intent, drop the class name ("wrap network images so a failure shows a placeholder"). Also rewrite the example paths and helpers (`testing.md`'s mirror example and `pumpApp`, `errors.md`'s code sample) with the app's own files and types.
2. `architecture.md`: copy, then replace the text between `<!-- fledge:app -->` and `<!-- /fledge:app -->` with the app's real **Layout** (a tree of one real feature), **Core** (one line each for where DI, router, HTTP client, theme, logging and env live, only those that exist) and **Models** (the models choice). In **Widgets**, name the app's own error/empty/image widgets, or describe them generically if it has none.
3. `state.md`, `routing.md`, `network.md`: copy `templates/stacks/<area>/<value>.md`, replace its `paths:` with globs from `dirs` (`lib/**/<dir>/**` and `test/**/<dir>/**`, state packs also the `view` dirs), and rename fledge's pieces as in 1. Keep the `<!-- fledge:pack ... -->` line.
   - **No pack** (`mobx`, `setstate`, `beamer`, `chopper`, `retrofit`, `graphql`, `other`): read 2-3 representative files of that area (a typical screen and its state holder, the API client) and write the rule file the same way the packs are written: same sections (`state`: Rules, Reading state in the UI, Errors, Tests; `network`: Rules, Errors, Tests; `routing`: Rules, Errors), 25-60 lines, real class and file names from the app as examples. Bring fledge's conventions over in the app's terms: wrap the smallest subtree instead of state locals at the top of `build`; nothing fails silently; no navigation inside state holders; tests per `testing.md`. Mark it `<!-- fledge:pack <area>/custom -->`.
   - A pack line that states wiring the app doesn't have (an `onUnknownRoute` page, a route observer, a typed API error, a release `ErrorWidget.builder`): keep it as the rule, and add "Not set up in this app yet" so no session assumes it exists. Collect these for CLAUDE.md "Project notes" (step 5) and the report.
   - `network: none`: no `network.md`.
   - `legacy` set: add one line at the top of the file: "Legacy `<x>` code still exists in `<dirs>`. Edit it in its own style; new code uses `<main>`."

## 5. CLAUDE.md and settings
- **CLAUDE.md** missing: copy `templates/CLAUDE.md` and fill it as `new-app` step 5 does. Then, either way, set **Stack** to one line from the profile and **Layout** to the app's folders, and make the run commands match: no flavors → `fvm flutter run` without `--flavor`/`-t`; no `build_runner` → drop the codegen line; no golden tests → drop the goldens line. Under "Project notes" add `Crash tool: <name>` (or `not set up yet (reportError only logs)`) and one line listing the "not set up yet" gaps from step 4.
- **CLAUDE.md** exists and isn't fledge's: keep all of it. Add fledge's `<important if>` blocks and a Stack line it lacks, under the user's text. Show what you added.
- `.claude/settings.json`: merge `templates/claude-settings.json` `permissions` (keep everything else). Add `deny` lines for the generated files this app has (`*.gr.dart` for auto_route, `*.config.dart` for injectable, `*.g.dart`, `*.freezed.dart`).
- `.gitignore`: append the lines from INSTALL.md 3.6. Don't copy `.gitattributes` into an existing repo unless the user asks (it renormalizes line endings across the repo).
- `.fvmrc`: `fvm use <version>` if chosen in step 2.

## 6. Optional pieces (only what the user said yes to)
Copied files keep their template paths (`lib/core/debug/`, `lib/core/widgets/`), even in a layer-first app: they import each other by those paths. Replace `{{PACKAGE}}`; if the app imports `package:material_ui/material_ui.dart` instead of `package:flutter/material.dart` (newer Flutter), switch the copied files to it too.
- **Debug-log + crash wrapper**: copy `templates/lib/core/debug/`, add `marionette_flutter` if missing, call the uncaught-error setup from the app's `main` the way `templates/lib/bootstrap.dart` does (only the `FlutterError.onError` / `PlatformDispatcher.onError` part, and the zone `print` hook if Marionette is added). Hook the state library's error callback into `reportError` too, as the state pack's Errors section describes: Bloc `Bloc.observer`, Riverpod a `final class ... extends ProviderObserver` overriding `providerDidFail`, passed to the root `ProviderScope(observers: [...])` (in `lib/core/debug/`). Existing crash SDK: put its call in `_send` (see `new-app` step 7). Don't touch other `main` code. Run `fvm flutter analyze` right after: the copied files must add no new issues.
- **AppNetworkImage**: copy `templates/lib/core/widgets/app_network_image.dart` (it needs the debug wrapper's `appLog`; without it, swap that call for the app's `names.log`). Add `lib/core/widgets` to `dirs.widgets`.
- **Marionette**: the binding from INSTALL.md 3.5, in the app's `main` (or each `main_<flavor>.dart`). With the debug wrapper added, pass `MarionetteConfiguration(logCollector: agentLogCollector)` as `templates/lib/bootstrap.dart` does, so `appLog` lines reach `get_logs`. Source imports `material_ui` / `cupertino_ui`: add `marionette_material` / `marionette_cupertino` and `.withMaterialUi()` / `.withCupertinoUi()` (3.5). `main` already sets up another binding (Sentry and similar): use `MarionetteBindingMixin` in it (3.5), never a second `ensureInitialized`. `marionette_flutter`'s version must equal the global `marionette_mcp` (`fvm dart pub global list`); differs: upgrade the older side (INSTALL.md 6).
Update `dirs` and `names` in the profile to the new files.

## 7. Dry run
`mode: skills`: skip 1 and 2 (no hook runs the checks).
1. `fvm dart "${CLAUDE_SKILL_DIR}/../../hooks/check.dart" --summary` (counts per check id over `lib/` and `test/`).
2. A check id with many hits (more than ~15) on code that follows the app's chosen pattern means the check doesn't fit this app: show two sample lines and ask "turn `<id>` off for this app, or keep it (existing code stays as is; only new edits get flagged)?" Turned off → add the id to `checksOff`. Never fix existing code in this skill.
3. Baseline: `fvm flutter analyze` and `fvm flutter test`. Record the counts (errors, warnings, failing tests); don't fix anything. Existing failures are the app's starting point, not adapt's job.

## 8. Report
1. The profile as a short table, the packs used (or "custom"), and the mode (hooks on or off).
2. Files written or changed (`git status --short`), one line each with why.
3. Dry run: check ids on/off with counts; analyze and test baseline.
4. **Don't commit.** Suggest `chore: adapt fledge to <state>/<router>/<network>`; commit only if the user asks.
5. Next: restart Claude Code so the new rules and hooks load, then `/fledge:plan-feature <feature>` or `/fledge:ticket <text>`. Later: re-run `/fledge:adapt` after changing a library; `/fledge:doctor` after updating fledge.
