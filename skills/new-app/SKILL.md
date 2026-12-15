---
name: new-app
description: Scaffold a new production-ready Flutter app with the fledge stack (Very Good CLI base, flavors, Cubit/Bloc, freezed, Dio, go_router, get_it), project rules, and per-project Claude Code plugins. For an existing app use adapt instead.
argument-hint: "<app_name> [one-line description]"
disable-model-invocation: true
---

# new-app

Create a new Flutter app in a subfolder of the current directory: `$ARGUMENTS`

Templates live in `${CLAUDE_SKILL_DIR}/templates/`. Use `fvm` for every Flutter/Dart command.

## 0. Check tools
Run and fix what's missing before anything else:
- `fvm --version` (required, stop if missing)
- `fvm dart pub global list` must include `very_good_cli`, `marionette_mcp` and `marionette_cli`; activate what's missing with `fvm dart pub global activate <name>`. Activate `marionette_mcp` and `marionette_cli` again even when present: it brings them to the latest version, which step 3's `pub add` also picks, and Marionette's `connect` refuses an app whose `marionette_flutter` version differs. Upgraded: tell the user to restart the Claude session so the MCP server runs the new version.
- `ffmpeg -version` works (for `/fledge:demo`; `winget install ffmpeg` / `brew install ffmpeg`). Missing: warn and continue.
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
4. Android build files (skip when `android` isn't a platform). Very Good CLI's template lags Flutter's: its Android files can be a major AGP version behind and still apply the Kotlin Gradle Plugin, which AGP 9 dropped (Flutter's migrator only switches built-in Kotlin off and warns). Match the pinned Flutter's own template:
   - Versions: get `flutterRoot` from `fvm flutter --version --machine`, then read `templateAndroidGradlePluginVersion`, `templateKotlinGradlePluginVersion` and `templateDefaultGradleVersion` from `<flutterRoot>/packages/flutter_tools/lib/src/android/gradle_utils.dart`. Use them for `com.android.application` and `org.jetbrains.kotlin.android` in `android/settings.gradle.kts` (keep both lines; plugins still need KGP on the classpath) and for `gradle-<version>-all.zip` in `android/gradle/wrapper/gradle-wrapper.properties`. Never lower a version the template already has.
   - AGP 9 or newer: migrate to built-in Kotlin (https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers). In `android/app/build.gradle.kts`: remove `id("kotlin-android")` (or `org.jetbrains.kotlin.android`) from `plugins`; move `kotlinOptions { jvmTarget = ... }` out of `android { }` into a top-level `kotlin { compilerOptions { jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_<n> } }` after it, `<n>` matching `compileOptions`; remove the `org.jetbrains.kotlin:kotlin-stdlib` dependency (built-in Kotlin adds it, and a pinned version can clash with the compiler); replace `getDefaultProguardFile("proguard-android.txt")` with `"proguard-android-optimize.txt"` (AGP 9 removed the former). In `android/gradle.properties` set `android.builtInKotlin=true` and `android.newDsl=false` (Flutter plugins still use the old DSL).
   - Step 6 builds an APK to prove it.

## 3. Packages
```
fvm flutter pub add dio pretty_dio_logger go_router get_it flutter_secure_storage shared_preferences freezed_annotation json_annotation package_info_plus marionette_flutter
fvm flutter pub add dev:build_runner dev:freezed dev:json_serializable dev:bloc_test dev:mocktail dev:alchemist dev:flutter_launcher_icons dev:flutter_native_splash
```
`flutter_bloc` and `bloc` already come with the template. Let pub pick the latest versions.

## 4. Core code
1. Copy `${CLAUDE_SKILL_DIR}/templates/lib/` into the app's `lib/`, `templates/test/` into `test/`, `templates/env/` to `env/`, and `templates/assets/` to `assets/`. In `pubspec.yaml` under `flutter:`, add `assets: [assets/mock_api/]` (fixtures for `MockApiInterceptor`, see `rules/network.md`).
2. Replace every `{{PACKAGE}}` with the app's package name, then run `fvm dart fix --apply` so import order and constructor style match this Dart version's lints. If the generated `app/view/app.dart` imports `package:material_ui/material_ui.dart` (newer Flutter), use that import instead of `package:flutter/material.dart` in the copied files too, and wire Marionette's integration for it, or the agent sees no buttons or fields: `fvm flutter pub add marionette_material`, import `package:marionette_material/marionette_material.dart` in `bootstrap.dart`, and call `.withMaterialUi()` on its `MarionetteConfiguration(...)` (same for `cupertino_ui` imported directly: `marionette_cupertino`, `.withCupertinoUi()`; INSTALL.md 3.5). The copied `test/app/view/app_test.dart` replaces the template's counter test.
3. Add these keys to every `lib/l10n/arb/*.arb` file (translate for other locales) and remove the counter keys:
   `homeTitle` "Home", `homeWelcome` "Welcome to <app name>", `retry` "Try again", `emptyDefault` "Nothing here yet", `errorNetwork` "No internet connection. Check your connection and try again.", `errorTimeout` "The server is taking too long. Try again.", `errorUnauthorized` "Your session has expired. Please sign in again.", `errorServer` "Something went wrong on our side. Try again later.", `errorUnknown` "Something went wrong. Try again.", `errorPageNotFound` "This page doesn't exist.", `goHome` "Go to home". Regenerate l10n the way the template does (`fvm flutter gen-l10n` if there is an `l10n.yaml`).
4. Wire it up:
   - `bootstrap.dart` is replaced by the template's copy (step 1). It starts Marionette in debug builds only, with log collection (`core/debug/agent_log.dart`) and `MarionetteDeviceConfig` (dark mode / text scale), and calls `configureDependencies()`. If the generated `bootstrap.dart` had extra setup (for example an extra observer), carry it over. App code logs with `appLog(...)` (a debug-only `debugPrint` wrapper agents can read) and reports failures with `reportError(...)` (`core/debug/error_reporter.dart`), never `print`/`log`. See `rules/errors.md`.
   - `app/view/app.dart` is replaced by the template's copy: `MaterialApp.router` with `appRouter`, light and dark themes from `core/theme/app_theme.dart`, and the l10n delegates. No dark mode: remove the `darkTheme:` line and `AppTheme.dark`.
   - Each `main_<flavor>.dart` keeps calling `bootstrap`. Flavor values come from `env/<flavor>.json`.
5. Add VS Code launch configs (`.vscode/launch.json`) for each flavor with `--dart-define-from-file=env/<flavor>.json`. Merge with the template's file if it exists.
6. Append to `.gitignore`: `*.jks`, `*.keystore`, `android/key.properties`, `docs/features/**/shots/*.tmp`, `build/symbols/`, `docs/**/demo/*.webm`, `.marionette/`. Copy `templates/gitattributes` to `.gitattributes` (LF line endings on every OS).
7. CI and PRs: the template already made `.github/workflows/main.yaml` (Very Good Workflows). In its `build` job set `flutter_version` to the version in `.fvmrc` and add `min_coverage: 0` (tests are chosen per feature, so a 100% gate would block every PR); keep the rest. Replace `.github/PULL_REQUEST_TEMPLATE.md` with `templates/github/pull_request_template.md` (it matches `/fledge:pr`).

## 5. Claude setup for this project
1. Copy `templates/CLAUDE.md` to the app root; fill `{{APP_NAME}}`, `{{APP_DESCRIPTION}}`, and `{{DARK_MODE}}` (`supported` or `not supported`).
2. Copy `templates/fledge.json` to `.claude/fledge.json` (the stack profile: fledge's defaults; see `templates/stacks/profile.md`). Copy `templates/rules/*.md` to `.claude/rules/`, then the default stack packs: `templates/stacks/state/bloc.md` → `.claude/rules/state.md`, `stacks/router/go_router.md` → `routing.md`, `stacks/network/dio.md` → `network.md` (as is, `fledge:pack` line included). Copy `templates/claude-settings.json` to `.claude/settings.json` (merge if the file exists). It blocks edits to generated files and makes `git commit` / `git push` ask first.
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
fvm flutter build apk --debug --flavor development -t lib/main_development.dart --dart-define-from-file=env/development.json
```
All must pass (skip the APK build when `android` isn't a platform). Fix the cause, never silence lints. Windows, `Unable to delete directory '...\build\app\kotlin\...'`: a stale daemon holds the files; run `./gradlew --stop` in `android/` and build again.

## 7. Crash reporting (ask first)
Uncaught errors, `AppBlocObserver.onError`, `safeRun` and unexpected `guard()` failures already go through `reportError()` in `lib/core/debug/error_reporter.dart`. Only its `_send` body (marked `CRASH_TOOL`) talks to the SDK. `_send` already receives the context keys (`flavor`, `route`) and the breadcrumbs: pass them on as the comment in `_send` shows.

If the app targets web, note that Crashlytics has no Flutter web support: suggest Sentry instead (or Sentry for web only).

Ask: "Which crash tool: Firebase Crashlytics (default), Sentry, Datadog, or later?"
- **Crashlytics**: the user runs `flutterfire configure` themselves (it needs their Google login), once per flavor. Add `firebase_core` + `firebase_crashlytics`, call `Firebase.initializeApp` in `bootstrap.dart` before `configureDependencies()`, and put `FirebaseCrashlytics.instance.recordError(...)` in `_send`.
- **Sentry**: add `sentry_flutter`; the user gives the DSN (put it in `env/<flavor>.json` as `SENTRY_DSN`; a DSN is not a secret). Wrap `runApp` with `SentryFlutter.init`, and put `Sentry.captureException(...)` in `_send`.
- **Datadog**: add `datadog_flutter_plugin`; the user gives the client token and site. Initialize `DatadogSdk` in `bootstrap.dart` with RUM enabled, and put `DatadogSdk.instance.rum?.addErrorInfo(...)` in `_send`.
- Write the chosen tool under "Project notes" in CLAUDE.md (`Crash tool: <name>`). Later: write `Crash tool: not set up yet (reportError only logs)`.
Never write tokens or keys anywhere but where the user tells you.

## 8. Device check
From the app root: `fvm dart "${CLAUDE_SKILL_DIR}/../../scripts/device.dart" check`. It only reads (`flutter devices`, `flutter emulators`, `adb devices`) and never boots anything.
- Exit 0: give its `Result:` line in the finish message (for example "runs on Chrome" or "boots Pixel_6_API_36 when the app runs").
- Exit 1 (nothing here can run the app's platforms, usual for an android+ios app on a PC with no emulator or phone): warn now, not halfway through a feature: "Nothing on this computer can run this app yet, so UI checks will be skipped." Show its options and ask which one: create an emulator (Android Studio's Device Manager; `fvm flutter emulators --create --name pixel` works only when an Android system image is already installed), plug in a phone, add web (`fvm flutter create --platforms web .`: no flavors or Crashlytics on web, so it's only for quick UI checks), or later. Add web or create an emulator only on the user's pick, then run `check` again.
- Notes it prints (an unauthorised phone, iOS needing a Mac): pass them on.

## 9. Finish
1. `git init` (if needed). Don't commit: suggest `chore: scaffold app with fledge` and commit only if the user asks.
2. Tell the user, in 4 lines: where the app is, how to run it, which device it runs on (step 8), and next step: open a new session in the app folder and run `/fledge:plan-feature <first-feature>`.
