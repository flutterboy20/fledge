# fledge

**A Flutter AI workflow for Claude Code.** Scaffold an app, plan each feature into session-sized tasks, build every task test-first in a fresh session, get a visual debrief when it's done, and ship it to the stores.

> *fledge* (v.): when a young bird grows its wings and leaves the nest. Here: your app, ready to ship.

```mermaid
flowchart LR
  A["/fledge:new-app"] --> B["/fledge:plan-feature"]
  B --> C["/fledge:next-task"]
  C -->|"one task per session"| C
  C --> D["/fledge:debrief"]
  D --> E["/fledge:store-ready"]
  E --> F["/fledge:release"]
  T["/fledge:ticket"] -.->|"small work, any time"| E
```

## Why

AI agents write Flutter fast but drift: big specs go stale, long sessions lose context, style changes from file to file. fledge keeps every session small and grounded:

- **No giant spec.** A feature is three short files: the plan (decisions), the tasks (what to build), and the tracker (status and a handoff note per task).
- **Session-independent.** Each task runs in a fresh session that reads only those files and the code. The tracker note tells the next session what it needs to know.
- **You pick the tests.** During planning you choose the test types and scenarios. Only those get written, test-first (red, green, refactor).
- **Guarantees, not requests.** A hook auto-fixes, formats, regenerates freezed code and analyzes every Dart file Claude edits, and feeds errors back right away.
- **Evidence, not claims.** Nothing is called done or fixed without a fresh check in the same session. Bugs get a root cause before a fix.
- **It learns your conventions.** When you correct something that applies generally, it proposes one line for the project rules, and adds it only with your OK.
- **It uses the app, not just the code.** Through [Marionette](https://marionette.leancode.co), verify taps, types and scrolls through the changed flow in the running app, reads its logs, checks dark mode and large text, and saves screenshots for the debrief. On macOS and Linux it also gets past permission dialogs, system pickers and WebViews (Marionette's native lane).
- **PRs show what was built.** `/fledge:demo` replays the flow from a small script, screenshots every step and can record a video. ffmpeg then builds a storyboard GIF, a grid, Before | After and Design | Built pairs, and a verified-steps log written from real command results. `/fledge:pr` embeds them.
- **Figma everywhere, fetched once.** Any figma.com link, in any skill, goes through `figma-frames`: screenshot downloaded by URL (no inline image), notes cached in `docs/design/` for every later session.
- **You review before anything is committed.** Changes stay uncommitted so the IDE shows the diff; you commit, or ask Claude to.
- **Senior-level code rules.** State is read through `BlocSelector` / `BlocBuilder` / `BlocListener` wrappers, not locals in `build`. Failure-prone code gets a try/catch at its boundary, every catch logs (`appLog`, debug only) and unexpected failures go to the crash tool (`reportError`). The screen never breaks on a silly bug: a widget that throws shows a small fallback, cubit methods run in `safeRun` so nothing stays stuck on loading, images and unknown routes have fallbacks, and `!` / hard `as` casts are flagged in UI code. Crash reports carry flavor, route and the last 30 log lines.
- **Per project.** Installed with `--scope project`, so it only loads in your Flutter repos.

## The stack

**New apps** (`new-app`): Cubit by default (Bloc only with a reason) · freezed + json_serializable · Dio with an auth/refresh interceptor · go_router · get_it · flavors (development, staging, production) · crash reporting through one `reportError()` (Crashlytics, Sentry or Datadog) · very_good_analysis · bloc_test, mocktail, alchemist goldens.

**Existing apps** (`adapt`): fledge fits your stack instead. It detects state management, router, HTTP client, DI, models and folders, writes `.claude/fledge.json`, and builds the rules and edit checks from ready-made packs (state: Cubit/Bloc, Riverpod, Provider, GetX · router: go_router, auto_route, Navigator · network: Dio, http) or, for anything else, from your own code. Nothing is migrated.

**Skills only** (no setup): without `.claude/fledge.json`, fledge's hooks stay off and the skills follow your app's own code, on any stack, with or without FVM. Turn the guardrails on later with `adapt`, or keep them off in an adapted app with `"mode": "skills"`. See [INSTALL.md 3.7](INSTALL.md).

## Commands

| Command | What it does |
|---|---|
| `/fledge:new-app <name>` | Very Good CLI base, packages, core code (Dio, Result, DI, router, env), project rules, per-project plugins, crash tool setup |
| `/fledge:adapt [--check-only]` | Existing app: detects its stack and folders, confirms with you, writes `.claude/fledge.json`, and fits the rules, `CLAUDE.md` and edit checks to it; dry-runs the checks over your code. Re-run after a library change |
| `/fledge:plan-feature <feature>` | Takes the ticket, your developer context and test cases; interview in Quick (~8 questions) or Deep (`--deep`: every edge case plus UX, performance, security, observability suggestions) mode, then how verify reaches each changed screen (`Reach:` home, open straight on it with a debug start route, mock data only for API screens that need it (per launch, never the env file), a fixed walk with a test account, or tests + golden only), and which test types to write (unit, widget, golden, integration, none); then writes `<f>_plan.md`, `<f>_tasks.md`, `<f>_tracker.md` |
| `/fledge:next-task [feature] [n]` | Picks the next task whose dependencies are done, builds it test-first, verifies, writes the handoff note, leaves the diff uncommitted for your review |
| `/fledge:ticket <rough text>` | Bug, design tweak or enhancement without the tracker; offers `plan-feature` if it turns out big |
| `/fledge:loop <feature \| ticket> [--deep]` | Runs a feature or ticket end to end: plans with you, then builds every task test-first in a fresh subagent with verify, a final verify, demo, one commit per task after your review, debrief and PR. Asks branch and demo type up front, then at each gate (commits, push); every stop or finish ends with where it stands and what to do next; `resume <f>` goes on after a stop. Not Claude Code's built-in `/loop` |
| `/fledge:debrief <feature>` | One-page HTML debrief: task flow, decisions, architecture and sequence diagrams, screenshots ([example](examples/auth_debrief.html)) |
| `/fledge:debug [problem]` | Root cause before any fix: reproduce, trace view → cubit → repository → Dio, test one hypothesis at a time, fix with a regression test; stops after three failed fixes |
| `/fledge:verify` | Codegen, format, analyze, tests; for UI changes, picks a device (phone, emulator, Chrome, or boots an emulator), drives the flow in the running app with Marionette and saves screenshots. Reaches deep screens only by the task's `Reach:` line, one try per level, and reports "not reached" instead of guessing |
| `/fledge:store-ready [android\|ios]` | Audits ids, icons, signing, permissions, privacy and Crashlytics against a store checklist |
| `/fledge:release [patch\|minor\|major]` | Version bump, changelog, obfuscated production bundle, symbol upload, tag; uploads only when you approve |
| `/fledge:demo <feature\|ticket> [--video]` | Replays a scripted flow in the running app: per-step screenshots, optional video, storyboard GIF + grid, Before \| After and Design \| Built pairs, verified-steps log |
| `/fledge:pr [feature\|ticket]` | PR description from the plan, tracker and demo (images linked by commit sha so they render); asks before pushing and creating it |
| `/fledge:doctor [--check-only]` | Checks toolchain, PATH, plugins and rules; syncs an app's copied rules, core files and settings with the current templates |

Claude may run `verify`, `debug` and `figma-frames` on its own; every other skill runs only when you type it.
Agents: `flutter-reviewer` (read-only review: rules, bugs, SOLID design, security, performance, accessibility, platform), `test-writer`, and `task-builder` (builds one task for `/fledge:loop`).
Design: how fledge applies SOLID (where each principle lives, the problem it solves, how it's enforced and extended, and the deliberate trade-offs) is in [docs/solid.md](docs/solid.md).
Hooks: post-edit (fix, format, codegen, analyze, fledge rule check), stop-gate (before a turn ends: when the turn edited Dart files, analyze + tests for changed files, so red work you left in the tree never blocks an unrelated reply; and a suggested commit message whenever the turn changed files; blocks once, then warns; cached when green) and session start (prints open features and the next task, and says when the hooks are off). Post-edit and stop-gate run only in an app whose `.claude/fledge.json` has `"mode": "full"`; anywhere else fledge is in skills-only mode. The rule checks read `.claude/fledge.json`, so they only flag what is wrong for the app's own stack, in its own folders.
Guards: `new-app` writes `.claude/settings.json` that blocks edits to generated files and asks before `git commit` / `git push` and anything that can wipe uncommitted work (`git reset --hard`, `checkout --`, `restore`, `clean`, `stash drop`, `rm -rf`). The rule check also blocks weakened tests (`skip:`, `@Skip`, `anything` matchers, `// ignore` without a reason).
Planning: `plan-feature` sends an Explore subagent to write a short **Code map** into the plan (so build sessions don't re-search), and shows the 2-3 riskiest assumptions before you approve. `CLAUDE.md` uses `<important if>` blocks so must-follow lines get attention when they apply.
MCP: `marionette` (drive the running debug app) and `context7` (current library docs, used only on the triggers in `rules/packages.md`), bundled with the plugin. Figma (your own Figma MCP) through the `figma-frames` skill.
Token use: MCP tool definitions are loaded on demand by Claude Code's tool search, so an unused server costs almost nothing. What costs tokens is tool *output*, so `rules/packages.md` keeps it small: CLI analyze/tests instead of whole-project MCP calls, `summaryOnly` widget trees, screenshots saved to files instead of inline, Figma screenshots by URL, and one narrow Context7 `query-docs` per question.

Privacy: the `context7` server is a remote service ([Context7](https://context7.com)); it receives library names and doc queries, never your code. Remove it from `.claude-plugin/plugin.json` if you don't want it.

## Feature files

```
docs/features/auth/
├─ auth_plan.md       goal, scope, decisions, API, risks
├─ auth_tasks.md      numbered tasks: done-when, depends on, touches
├─ auth_tracker.md    | # | Task | Status | Note for next task |
├─ auth_loop.md       /fledge:loop state: phase, run log, gate answers
├─ shots/             screenshots from verify
├─ demo/              /fledge:demo: flow.json, shots/, storyboard.gif/.png, pairs/, flow.mp4, steps.md
└─ auth_debrief.html  generated by /fledge:debrief
```

Git: one branch per feature (`feat/<feature>`). fledge never commits on its own: each task's changes stay uncommitted so you review the diff in your IDE, then commit yourself or tell Claude to (it suggests a message like `feat(auth): #3 Login screen`).

## Install

Full step-by-step guide (Windows and macOS, new app or existing app, day-to-day use): **[INSTALL.md](INSTALL.md)**. Short version:

**Once per machine**
1. Flutter, ideally through [FVM](https://fvm.app) (apps with a `.fvmrc` run on their pinned version; without FVM fledge uses `flutter` / `dart` from PATH). The hooks and MCP servers (official Dart server, Marionette) start plain `dart`, so `dart` must be on `PATH`. With FVM, put the fvm default SDK there:
   - Windows: `%USERPROFILE%\fvm\default\bin` **and** `%USERPROFILE%\fvm\default\bin\cache\dart-sdk\bin` (the second holds the real `dart.exe`; MCP servers can't start `dart.bat`)
   - macOS/Linux: `~/fvm/default/bin`
2. Global tools: `fvm dart pub global activate very_good_cli`, `fvm dart pub global activate marionette_mcp` and `fvm dart pub global activate marionette_cli` (screenshots to file, video). For `/fledge:demo`: ffmpeg (`winget install ffmpeg` / `brew install ffmpeg`).
3. Register the marketplaces. This only records where the plugins live and loads nothing:
   ```
   claude plugin marketplace add flutterboy20/fledge
   claude plugin marketplace add flutter/agent-plugins
   ```

**Per project**
```
claude plugin install fledge@fledge --scope project
claude plugin install dart-flutter@dart-flutter --scope project
```
For a brand-new app, run those two commands in your apps workspace folder, then run `/fledge:new-app <name>` there. It creates the app in a subfolder and installs both plugins in it at project scope.

## What `new-app` puts in each app

- `CLAUDE.md`: short project facts and commands
- `.claude/fledge.json`: the stack profile (state, router, network, DI, folders, names) that hooks, doctor and the skills read
- `.claude/rules/`: `principles.md`, `architecture.md`, `state.md`, `routing.md`, `network.md`, `errors.md`, `packages.md`, `testing.md`. `state.md`, `routing.md` and `network.md` come from the stack packs in `skills/new-app/templates/stacks/`. Path-scoped, so the state rules load only when Claude works on state or UI code, and so on.
- `lib/core/`: `createDio` + `AuthInterceptor` (queued refresh), `guard()` → `Result<T>`, `AppFailure`, `TokenStorage`, `Env`, get_it setup, `GoRouter`, light + dark `AppTheme`, `appLog()` (debug-only `debugPrint`, kept as crash breadcrumbs), `reportError()` (the one door to the crash tool) + `setCrashContext()`, `SafeRun` cubit mixin, `ErrorView` / `EmptyView` / `ErrorFallback` + localized failure messages, `AppNetworkImage`, `RouteErrorPage`, `MockApiInterceptor` (JSON fixtures in `assets/mock_api/` while the API isn't ready)
- `lib/bootstrap.dart`: global error handlers (`FlutterError.onError`, `PlatformDispatcher.onError`, `AppBlocObserver`, release `ErrorWidget.builder`), Marionette in debug builds only, with log collection and device config (dark mode, text scale), all in one zone
- `test/`: app, home page, interceptor and error-mapping tests, as examples of the testing rules
- `.gitattributes`: LF line endings on every OS

## Tested

Last end-to-end run: Windows 11, Flutter 3.50.0 / Dart 3.14, Very Good CLI 1.6.0, marionette 0.7.0. `new-app` scaffolded a demo app; analyze clean, 12 tests passed; hooks ran from the installed plugin; Marionette connected to the app in Chrome, listed elements, read logs, switched dark mode and text scale, and took screenshots.

Marionette 1.0 check (2026-12-15, Flutter 3.50.1, marionette 1.0.0, `fledge_demo` in Chrome with `marionette_material`): `doctor --required-ui-library material_ui` reported the integration configured; elements listed through the `http://…=/` URI; tap, logs, 1.5× text scale and screenshot worked; `demo.dart` ran a 2-step flow and built the storyboard. Analyze clean, 21 tests passed. The native lane wasn't tried (it needs macOS or Linux).

Known limits: on Flutter web, flavors aren't supported and Marionette's `hot_restart` fails (relaunch instead). iOS builds need macOS. Marionette's native lane (system dialogs, pickers, WebViews) runs only on macOS and Linux hosts. The app's `marionette_flutter` must be the exact version of the global `marionette_mcp` / `marionette_cli`.

## Developing fledge

Evals in `evals/` check the core rules (no auto-commit, BlocSelector wrapping, error handling) against a tiny scaffolded app. Run them by hand before a release; see `evals/README.md`. Rule checks alone: `fvm dart hooks/check.dart --strict` inside an app.

Installed copies are snapshots, and `plugin update` compares the version number. After changing fledge: bump `version` in `.claude-plugin/plugin.json`, commit, then in each project run `claude plugin marketplace update fledge` and `claude plugin update fledge@fledge`, and restart Claude Code.

## Credits

- Interview step adapted from Matt Pocock's [`grill-me`](https://github.com/mattpocock/skills), and the test-first loop from his `tdd` skill.
- Working principles adapted from the Karpathy-inspired [CLAUDE.md guidelines](https://github.com/forrestchang/andrej-karpathy-skills).
- The "simplest thing" ladder (reuse, SDK, existing package, one line, then new code) adapted from Dietrich Gebert's [ponytail](https://github.com/dietrichgebert/ponytail).
- `debug` and the evidence rule adapted from Jesse Vincent's [superpowers](https://github.com/obra/superpowers) (`systematic-debugging`, `verification-before-completion`).
- Reviewer checklist and the Learn step adapted from [ECC](https://github.com/affaan-m/ECC) (`flutter-dart-code-review`, `continuous-learning`).
- Works with the official [Dart and Flutter plugin](https://github.com/flutter/agent-plugins) (skills + Dart MCP server).
- App base from [Very Good CLI](https://cli.vgv.dev).
- App driving by [Marionette MCP](https://github.com/leancodepl/marionette_mcp) from LeanCode.

MIT License.
