---
name: verify
description: Verify Flutter changes before calling work done - codegen, format, analyze, tests, and for UI changes a run on a device with a screenshot. Use after any code change in a fledge project.
---

# verify

**No claim without fresh evidence.** "Done", "fixed", "passing" are only allowed right after running the check in this session and reading its output. Not from memory, not from an earlier run, not "should work". (Adapted from obra/superpowers `verification-before-completion`.)

Run in order. Stop at the first failure, find the cause with the `debug` skill, and rerun from that step. Never weaken a test or ignore a lint to pass.

**Any app.** Commands are written with `fvm`: drop it when the app has no `.fvmrc`. No `.claude/rules/` (skills-only mode, or an app fledge didn't set up): follow the app's own code instead. Read 2-3 files of the same kind first and match their state handling, error handling, logging and tests.

1. **Codegen** (only if freezed/JSON/l10n sources changed): `fvm dart run build_runner build -d`
2. **Format**: `fvm dart format lib test`
3. **Analyze**: `fvm flutter analyze`. Must report no issues.
4. **Tests**: first the test files for what changed, then the whole suite: `fvm flutter test`.
5. **UI check** (only if widgets or flows changed). Use the app like a user would, with the **marionette** MCP tools:
   - No Marionette binding in the app (`MarionetteBinding` in `main`; usual in apps fledge didn't set up): skip the walk, report "UI check skipped: no Marionette binding", and offer to add it (debug builds only, `${CLAUDE_SKILL_DIR}/../../INSTALL.md` 3.5) with the user's OK.
   - App not running: start the development build in the background on an available device or emulator, with the run command from `CLAUDE.md` (fledge apps: `fvm flutter run --flavor development -t lib/main_development.dart --dart-define-from-file=env/development.json`; no command there: `lib/main_<flavor>.dart` files mean flavors, use the development one; otherwise plain `flutter run`) and read the `ws://…/ws` URI from its output ("Debug service listening on ..."). Connect marionette to that URI. No phone or emulator but Chrome is available: run with `-d chrome` and **without** `--flavor` (flavors aren't supported on web).
   - `get_interactive_elements`, then walk the changed flow with `tap`, `enter_text`, `scroll_to`, `press_back_button`. Check each step's result, including error states.
   - `get_logs`: no exceptions or overflow errors during the walk.
   - Screenshot the final state to a file, not inline: `marionette --uri <ws> take-screenshots -o docs/features/<f>/shots/<n>-<slug>.png` (or MCP `take_screenshots` with `inline: false`). Look at the image once with Read. Inline screenshots on every step cost image tokens; take them only when you need to see something mid-walk.
   - Design to compare (`docs/design/<slug>.png`, or a figma.com link → `figma-frames` skill first): build a Design | Built pair as `figma-frames` step 4 says, look at it once and list visible differences (layout, spacing, colors, text).
   - Screens that load data: also walk the empty and error states (mock fixtures make this easy, see `.claude/rules/network.md`).
   - For new screens, also check with `set_device_config`, following "App settings" in `CLAUDE.md`:
     - Large text (`text_scale: 1.5`): always, unless CLAUDE.md says it's not supported. Nothing clipped or unreadable.
     - Dark mode: only if CLAUDE.md says `Dark mode: supported`. No setting there: check `app.dart` for a `darkTheme`; none means skip, and say "dark mode: not supported, skipped".
     - Reset to defaults afterwards (`text_scale: 1.0`, `dark_mode: false`).
   - After code edits while the app runs: `hot_reload` (or `hot_restart` for state/init changes) instead of relaunching. On web, Marionette's `hot_restart` fails; stop and relaunch `flutter run` instead.
   - The agent can't see a custom widget: it needs the Marionette configuration (`.claude/rules/architecture.md`, UI section).
   - No device available: say so plainly. Don't claim the UI was checked.

Report as a short checklist with the real result of each step, for example:
```
✓ analyze: no issues
✓ tests: 42 passed
✓ UI: login screen, screenshot docs/features/auth/shots/3-login.png
✓ large text: no clipping · – dark mode: not supported, skipped
```
