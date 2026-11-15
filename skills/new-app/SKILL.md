---
name: new-app
description: Scaffold a new production-ready Flutter app with the fledge stack (Very Good CLI base, flavors, Cubit/Bloc, freezed, Dio, go_router, get_it), project rules, and per-project Claude Code plugins.
argument-hint: "<app_name> [one-line description]"
disable-model-invocation: true
---

# new-app

Create a new Flutter app in a subfolder of the current directory: `$ARGUMENTS`

Templates live in `${CLAUDE_SKILL_DIR}/templates/`. Use `fvm` for every Flutter/Dart command.

## 0. Check tools
Run and fix what's missing before anything else:
- `fvm --version` (required, stop if missing)
- `fvm dart pub global list` must include `very_good_cli` and `marionette_mcp`; activate what's missing with `fvm dart pub global activate <name>`
- `git --version`

## 1. Ask (one message, with defaults)
- App name (snake_case) and one-line description, if not given in the arguments
- Org / application id (default `com.<user>.<app_name>`)
- Flutter version (default: the fvm global, from `fvm list`)
- Platforms (default: android, ios)
- Dark mode support (default: yes)

## 2. Create
1. Run Very Good CLI through pub (works in every shell, including Git Bash on Windows where `very_good.bat` can't be called by name): `fvm dart pub global run very_good_cli:very_good create flutter_app <app_name> --description "<desc>" --org-name <org> --platforms <platforms>`. If a flag is rejected, check `... create flutter_app --help`.
2. `cd <app_name>` and `fvm use <version> --force` (writes `.fvmrc`).
3. Delete the counter sample: `lib/counter/` and `test/counter/`.

## 3. Packages
```
fvm flutter pub add dio pretty_dio_logger go_router get_it flutter_secure_storage shared_preferences freezed_annotation json_annotation package_info_plus marionette_flutter
fvm flutter pub add dev:build_runner dev:freezed dev:json_serializable dev:bloc_test dev:mocktail dev:alchemist dev:flutter_launcher_icons dev:flutter_native_splash
```
`flutter_bloc` and `bloc` already come with the template. Let pub pick the latest versions.

## 4. Core code
1. Copy `${CLAUDE_SKILL_DIR}/templates/lib/` into the app's `lib/`, `templates/test/` into `test/`, and `templates/env/` to `env/`.
2. Replace every `{{PACKAGE}}` with the app's package name, then run `fvm dart fix --apply` so import order and constructor style match this Dart version's lints. If the generated `app/view/app.dart` imports `package:material_ui/material_ui.dart` (newer Flutter), use that import instead of `package:flutter/material.dart` in the copied files too. The copied `test/app/view/app_test.dart` replaces the template's counter test.
3. Add `homeTitle` and `homeWelcome` to every `lib/l10n/arb/*.arb` file; remove the counter keys. Regenerate l10n the way the template does (`fvm flutter gen-l10n` if there is an `l10n.yaml`).
4. Wire it up:
   - `bootstrap.dart` is replaced by the template's copy (step 1). It starts Marionette in debug builds only, with log collection (`core/debug/agent_log.dart`) and `MarionetteDeviceConfig` (dark mode / text scale), and calls `configureDependencies()`. If the generated `bootstrap.dart` had extra setup (for example an extra observer), carry it over. Use `appLog(...)` instead of `print`/`log` in app code so agents can read it.
   - `app/view/app.dart` is replaced by the template's copy: `MaterialApp.router` with `appRouter`, light and dark themes from `core/theme/app_theme.dart`, and the l10n delegates. No dark mode: remove the `darkTheme:` line and `AppTheme.dark`.
   - Each `main_<flavor>.dart` keeps calling `bootstrap`. Flavor values come from `env/<flavor>.json`.
5. Add VS Code launch configs (`.vscode/launch.json`) for each flavor with `--dart-define-from-file=env/<flavor>.json`. Merge with the template's file if it exists.
6. Append to `.gitignore`: `*.jks`, `*.keystore`, `android/key.properties`, `docs/features/**/shots/*.tmp`. Copy `templates/gitattributes` to `.gitattributes` (LF line endings on every OS).

## 5. Claude setup for this project
1. Copy `templates/CLAUDE.md` to the app root; fill `{{APP_NAME}}`, `{{APP_DESCRIPTION}}`, and `{{DARK_MODE}}` (`supported` or `not supported`).
2. Copy `templates/rules/*.md` to `.claude/rules/`.
3. Install plugins for this project only:
   ```
   claude plugin install fledge@fledge --scope project
   claude plugin install dart-flutter@dart-flutter --scope project
   ```
   If the `dart-flutter` marketplace is missing: `claude plugin marketplace add flutter/agent-plugins`.
4. Create `docs/features/` with a `.gitkeep`.

## 6. Verify
```
fvm dart run build_runner build -d
fvm flutter analyze
fvm flutter test
```
All three must pass. Fix the cause, never silence lints.

## 7. Firebase Crashlytics (ask first)
Ask: "Set up Crashlytics now? It needs your Firebase project." If yes, the user runs `flutterfire configure` themselves (it needs their Google login), once per flavor. Then add `firebase_core` + `firebase_crashlytics` and, in `bootstrap.dart`, initialize Firebase and route `FlutterError.onError` and `PlatformDispatcher.instance.onError` to Crashlytics outside the development flavor. If no, note it under "Project notes" in CLAUDE.md as pending.

## 8. Finish
1. `git init` (if needed), `git add -A`, `git commit -m "chore: scaffold app with fledge"`.
2. Tell the user, in 3 lines: where the app is, how to run it, and next step: open a new session in the app folder and run `/fledge:plan-feature <first-feature>`.
