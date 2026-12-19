---
name: doctor
description: Check a fledge Flutter app and this machine - toolchain, PATH, MCP servers, plugin version, stack profile, rule checks - and bring the app's copied rules, core files, settings and CI up to date with the current fledge templates and its stack packs, keeping project-specific lines. Never commits.
argument-hint: "[--check-only]"
disable-model-invocation: true
---

# doctor

Arguments: `$ARGUMENTS` (`--check-only`: report, change nothing).

Templates: `${CLAUDE_SKILL_DIR}/../new-app/templates/`. Run every check for real; never mark one from memory.

Commands are written with `fvm`: drop it when the app has no `.fvmrc`. No `.claude/fledge.json` is **skills-only mode**, not an error: run section 1 without the Stack profile and Rule checks rows, skip sections 2 and 3, and end the report with one line: "Skills-only mode: fledge's hooks are off. `/fledge:adapt` turns on the guardrails for this app's stack."

## 1. Machine and project
| Check | How | Fix hint |
|---|---|---|
| Flutter | `.fvmrc`: `fvm --version` works and `fvm flutter --version` matches it. No `.fvmrc`: `flutter --version` (fvm is optional) | `fvm use <version>` |
| `dart` on PATH (hooks, MCP servers) | `where dart` / `which dart` resolves to a real `dart.exe` (Windows: `...\fvm\default\bin\cache\dart-sdk\bin`) | README "Once per machine" |
| Global tools | `fvm dart pub global list` has `very_good_cli`, and `marionette_mcp` and `marionette_cli` at 1.0 or newer, both on the same version | `fvm dart pub global activate <name>` |
| Marionette version (app has `marionette_flutter`) | its version in `pubspec.lock` equals the global `marionette_mcp` / `marionette_cli` version (`connect` refuses any mismatch); `marionette_material` / `marionette_cupertino`, if present, match too | upgrade the older side: `fvm flutter pub upgrade --major-versions marionette_flutter` (and the UI packages), or activate the global tools again (INSTALL.md 6) |
| Marionette UI integration (app has `marionette_flutter`) | grep `lib/` for `package:material_ui/` and `package:cupertino_ui/` imports (source, not `pubspec.lock`). Each one imported needs its package (`marionette_material` / `marionette_cupertino`) in `pubspec.yaml` and `.withMaterialUi()` / `.withCupertinoUi()` on the `MarionetteConfiguration` in `bootstrap.dart` or `main` | INSTALL.md 3.5 |
| ffmpeg (demo) | `ffmpeg -version` | `winget install ffmpeg` / `brew install ffmpeg` |
| Device | `fvm dart "${CLAUDE_SKILL_DIR}/../../scripts/device.dart" check` (add `--want` from `run.prefer` in the profile): exit 0. It never boots anything | its listed options (plug in a phone, create an emulator, or add web with the user's OK) |
| Gitignore | `.gitignore` has `docs/**/demo/*.webm`, `.marionette/` | append them |
| Plugins | `claude plugin list` shows `fledge` and `dart-flutter` for this project; fledge version vs `${CLAUDE_SKILL_DIR}/../../.claude-plugin/plugin.json` | `claude plugin marketplace update fledge`, then `claude plugin update fledge@fledge` |
| Stack profile | `.claude/fledge.json` exists, `mode` is `full` (hooks on) or `skills` (hooks off, say so); `fvm dart "${CLAUDE_SKILL_DIR}/../../hooks/check.dart" --list` prints no "using defaults" line; the profile still matches `pubspec.yaml` (no state/router/network package it names was removed, none added) | `/fledge:adapt` (re-run after a library change) |
| Rule checks (mode `full`) | `fvm dart "${CLAUDE_SKILL_DIR}/../../hooks/check.dart" --strict` | fix, or `// fledge:allow <reason>`, or the id in `checksOff` |
| Analyze, tests | `fvm flutter analyze`, `fvm flutter test` | `debug` skill |
| Android build (`android/` exists) | AGP in `android/settings.gradle.kts` is not below the pinned Flutter's `templateAndroidGradlePluginVersion` (see `new-app` step 2.4); with AGP 9+, `android/app/build.gradle.kts` doesn't apply `kotlin-android` and `android/gradle.properties` has `android.builtInKotlin=true` | `new-app` step 2.4 |
| Crash tool | CLAUDE.md "Project notes" has `Crash tool:`; `_send` in `lib/core/debug/error_reporter.dart` calls an SDK | `new-app` step 7 |

## 2. Drift from the templates
No `.claude/fledge.json` (skills-only mode): stop here, there is nothing to sync; suggest `/fledge:adapt` only for the guardrails. Its packs decide what the rules are compared against; comparing with fledge's defaults would undo an app's own stack. (Apps set up before 0.5 have no profile and rules without `fledge:pack` lines: adapt handles them.)

Compare the app's copies with the templates (replace `{{PACKAGE}}` with the app's package name before comparing):
- `.claude/rules/*.md` vs `templates/rules/*.md` (missing files too), and `state.md` / `routing.md` / `network.md` vs the pack named in their `<!-- fledge:pack <area>/<name> -->` line (`templates/stacks/<area>/<name>.md`). Compare what the app's copy would be: the pack's text with the app's `paths:` and the app's names for fledge's pieces (adapt step 4). A `<area>/custom` file has no template: only check it still has the sections `stacks/README.md` lists. Text between `<!-- fledge:app -->` and `<!-- /fledge:app -->` is the app's: never compare or sync it. A pack line that no longer matches the profile (`fledge:pack state/bloc` but `"state": "riverpod"`): report it, and fix by re-running `/fledge:adapt`, not by syncing.
- `lib/core/**` and `lib/bootstrap.dart` vs `templates/lib/` (only files that exist in the templates **and** in the app: an adapted app may have only some, or none). A template file the app lacks but a compared file imports (`core/router/start_location.dart` for `app_router.dart`) is listed too, as "new, needed by <file>", with its test from `templates/test/`.
- `.claude/settings.json` `permissions` vs `templates/claude-settings.json`
- `CLAUDE.md` structure vs `templates/CLAUDE.md` (its `<important if>` blocks). On sync, adopt the template's structure but keep the app's name, description, settings values and every Project note.
- `.github/PULL_REQUEST_TEMPLATE.md` vs `templates/github/pull_request_template.md`; `.github/workflows/main.yaml` `flutter_version` matches `.fvmrc` (see `new-app` step 4)
- `.gitattributes` vs `templates/gitattributes`

For each file that differs, show a short summary (what the template adds or changes), not the whole diff.

## 3. Sync (skip with `--check-only`)
Ask once: "Update these files to the current templates?" (list them). On yes:
- **Rules**: take the template's (or pack's) text with the app's `paths:` and names, keep the `fledge:app` sections as they are, then re-add every project-specific line the app added (lines from the Learn step, project notes). When unsure whether a line is project-specific, keep it and say so.
- **Core code**: apply the template's changes but keep app changes (extra interceptors, registrations, routes). Never overwrite `injection.dart` registrations or `app_router.dart` routes, and keep the app's `.withMaterialUi()` / `.withCupertinoUi()` calls and their imports in `bootstrap.dart`. Copy the "new, needed by" files with them, so the synced file still builds.
- **Settings**: merge `permissions` entries; keep everything else (`enabledPlugins`, the user's own rules). Drop `Write(...)` deny lines fledge added before 0.6: Claude Code never matches them (it warns at start-up), and the `Edit(...)` lines already block writes.
- **New files** (CI, PR template, new rules, new core files): copy as is.
- New core files that need l10n keys or assets (see `new-app` steps 3 and 4): add those too.
Then run `fvm dart run build_runner build -d` if needed, `fvm flutter analyze`, `fvm flutter test`. Fix what the sync broke.

## 4. Report
One table: check · ✓ / ✗ / needs you · one-line evidence or fix. Then the files changed (`git status --short`). **Don't commit**; suggest `chore: sync fledge templates` and commit only if the user asks.
