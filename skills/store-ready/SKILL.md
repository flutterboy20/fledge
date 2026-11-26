---
name: store-ready
description: Audit a Flutter app for Google Play / App Store readiness (ids, icons, signing, permissions, privacy, Crashlytics, builds) and fix what can be fixed safely, with the user's OK.
argument-hint: "[android|ios|both]"
disable-model-invocation: true
---

# store-ready

Target: `$ARGUMENTS` (default: android; iOS needs macOS or a cloud Mac).

Commands are written with `fvm`: drop it when the app has no `.fvmrc`. Checklist items marked *(fledge)* name fledge's own pieces: in an app without them, check the same intent with the app's own code, or mark the item n/a.

1. Go through `${CLAUDE_SKILL_DIR}/checklist.md`. For each item, check the real files and commands; never mark an item from memory.
2. Report one table: item · ✓ / ✗ / needs you · one-line evidence or fix.
3. Offer fixes grouped by type and apply only what the user approves:
   - **I can do it**: icon/splash config and generation, manifest cleanup, version bump, logging off, gitignore, R8 config.
   - **Needs you**: creating the keystore (you pick and keep the passwords), Firebase setup, privacy policy text and URL, store console forms, screenshots on a real device.
4. Never create, print, or commit keystore passwords or other secrets. Point to where they go instead.
5. Finish with a production release build to prove it compiles, and list what's left before `/fledge:release`.
