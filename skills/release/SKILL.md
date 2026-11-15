---
name: release
description: Cut a release - bump version, write the changelog from commits, build the production app bundle, tag, and prepare the upload. Never uploads to a store without explicit approval.
argument-hint: "[patch|minor|major]"
disable-model-invocation: true
---

# release

Bump: `$ARGUMENTS` (default: patch).

1. **Preflight**: clean git tree, on the main branch, `verify` skill passes. If `/fledge:store-ready` has never passed for this app, say so and suggest it first.
2. **Version**: in `pubspec.yaml`, bump `x.y.z` by the requested part and always increment the build number (`+N`). Show old → new.
3. **Changelog**: from conventional commits since the last `v*` tag (`git log <tag>..HEAD --oneline`), prepend a section to `CHANGELOG.md`: Features, Fixes, Other. Plain user-facing wording. Also draft a short "What's new" text (max 500 characters) for the store listing.
4. **Build**: `fvm flutter build appbundle --release --flavor production -t lib/main_production.dart --dart-define-from-file=env/production.json`. Report the `.aab` path and size. iOS: `fvm flutter build ipa` with the same flags, only on macOS.
5. **Commit and tag**: `chore(release): vX.Y.Z` and tag `vX.Y.Z`. Ask before pushing.
6. **Upload**: ask first, every time. If fastlane is configured: `fastlane supply --aab <path> --track internal`. Otherwise give the manual steps: Play Console → Testing → Internal testing → Create release → upload the `.aab` → paste "What's new".
