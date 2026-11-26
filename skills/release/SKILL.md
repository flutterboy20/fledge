---
name: release
description: Cut a release - bump version, write the changelog from commits, build the production app bundle, tag, and prepare the upload. Never uploads to a store without explicit approval.
argument-hint: "[patch|minor|major]"
disable-model-invocation: true
---

# release

Bump: `$ARGUMENTS` (default: patch).

Commands are written with `fvm`: drop it when the app has no `.fvmrc`.

1. **Preflight**: clean git tree, on the main branch, `verify` skill passes. If `/fledge:store-ready` has never passed for this app, say so and suggest it first.
2. **Version**: in `pubspec.yaml`, bump `x.y.z` by the requested part and always increment the build number (`+N`). Show old → new.
3. **Changelog**: from conventional commits since the last `v*` tag (`git log <tag>..HEAD --oneline`), prepend a section to `CHANGELOG.md`: Features, Fixes, Other. Plain user-facing wording. Also draft a short "What's new" text (max 500 characters) for the store listing.
4. **Build** (obfuscated; the command is for fledge apps, so without flavors drop `--flavor` and `-t`, and without `env/production.json` drop `--dart-define-from-file`): `fvm flutter build appbundle --release --flavor production -t lib/main_production.dart --dart-define-from-file=env/production.json --obfuscate --split-debug-info=build/symbols/vX.Y.Z`. Report the `.aab` path and size. iOS: `fvm flutter build ipa` with the same flags, only on macOS. Fledge apps: check `USE_MOCK_API` is not set for production.
5. **Symbols**: obfuscated stack traces are unreadable without them. Upload `build/symbols/vX.Y.Z` to the crash tool named in CLAUDE.md "Project notes" (ask first; it needs the user's login):
   - Crashlytics: `firebase crashlytics:symbols:upload --app=<firebase-app-id> build/symbols/vX.Y.Z`
   - Sentry: `fvm dart run sentry_dart_plugin` (reads `sentry:` config in `pubspec.yaml`)
   - Datadog: `datadog-ci flutter-symbols upload --service-name <service> --dart-symbols-location build/symbols/vX.Y.Z --flavor production --version X.Y.Z`
   Keep the folder; `build/symbols/` is git-ignored.
6. **Commit and tag**: show the diff summary and ask first. On yes: commit `chore(release): vX.Y.Z` and tag `vX.Y.Z`. Ask again before pushing.
7. **Upload**: ask first, every time. If fastlane is configured: `fastlane supply --aab <path> --track internal`. Otherwise give the manual steps: Play Console → Testing → Internal testing → Create release → upload the `.aab` → paste "What's new".
