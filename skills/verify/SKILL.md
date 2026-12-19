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
   - **Reach the screen** as the task's `Reach:` line says (a ticket: its restated `Reach:`). No line: `home` when the change is on the start screen (add `· data default` when the plan says its API isn't ready); otherwise ask once, or report not reached when nobody can answer (a subagent). One try per level, never back up, never tap around to find a screen:
     - `home`: start the app as below.
     - `open <path>`: start it as below, adding `--dart-define=START_ROUTE=<path>`. The first listing doesn't show that screen: not reached.
     - `walk <taps> · user <who> (<file>)`: start it as below, then do exactly the listed taps, signing in with the account from that seed file. After each tap, poll the listing for the next target (up to ~10 s). Listing exactly as before the tap (nothing changed): the tap was lost, so repeat that same tap once; never a different one. Target still missing: not reached, no other taps.
     - `· data <scenario>` or `· data default` at the end of any of these: fake API data for this launch only. Add `--dart-define=USE_MOCK_API=true`, plus `--dart-define=MOCK_SCENARIO=<scenario>` for a scenario (not for `default`). A `--dart-define` beats the same key in `--dart-define-from-file`, whatever the order, so the env file stays as it is: never edit `USE_MOCK_API` there. Mock answers come only in the development flavor (`dio_client.dart`). No `data` part: no mock flags; the app talks to whatever the env file says.
     - Windows, from Git Bash (the Bash tool): start the command with `MSYS_NO_PATHCONV=1`. Without it Git Bash rewrites `START_ROUTE=/orders/42` into `C:/Program Files/Git/orders/42`, the app quietly opens home, and the check ends "not reached". PowerShell doesn't do this.
     - `tests only`, or a level above failed: no walk. Report `– UI: <screen> not reached (<why>)`, with the screen's golden image path if it has one. Never a ✓ for it.
   - App not running: **pick the device** with `fvm dart "${CLAUDE_SKILL_DIR}/../../scripts/device.dart" pick [--want <platforms>]`, from the app root. `--want`: the plan's `Run on:` line (feature work), else `run.prefer` in `.claude/fledge.json`, else leave it out (phone, then running emulator, then Chrome, then it boots an emulator). It prints JSON: use its `id` as `-d <id>`, and pass `--flavor` only when `flavor` is true (web has no flavors). `booted: true`: say you started that emulator. Pass on its `notes` (an unauthorised phone, iOS on Windows). Exit 1: nothing can run the app; report the `error` and `options` and skip the walk. Never add a platform (`flutter create --platforms web`) without the user's OK.
   - Then start the development build in the background on that device, with the run command from `CLAUDE.md` (fledge apps: `fvm flutter run -d <id> --flavor development -t lib/main_development.dart --dart-define-from-file=env/development.json`; no command there: `lib/main_<flavor>.dart` files mean flavors, use the development one; otherwise plain `flutter run -d <id>`) and read the `ws://…/ws` URI from its output ("Debug service listening on ..."). On Chrome, add `--web-browser-flag=--disable-backgrounding-occluded-windows --web-browser-flag=--disable-renderer-backgrounding --web-browser-flag=--disable-background-timer-throttling`: each run opens a new Chrome window, often behind others, and Chrome then throttles its frames, so about half the taps get lost (seen in a fledge lab app; 0 lost with the flags). On web the URI prints before the app has loaded: poll `get_interactive_elements` until it answers instead of waiting a fixed time. Connect marionette to that URI, with `required_ui_libraries` set from the app's source imports: `material_ui` and/or `cupertino_ui` (grep `lib/` for `package:material_ui/` / `package:cupertino_ui/`; the lockfile doesn't count), `[]` for neither.
     - "Version mismatch": the app's `marionette_flutter` and the global `marionette_mcp` differ. Report it with the fix from `${CLAUDE_SKILL_DIR}/../../INSTALL.md` 6 and skip the walk; don't change versions without the user's OK.
     - Missing UI integration: the agent would see no buttons or fields. With the user's OK add it (INSTALL.md 3.5), `hot_restart` (or relaunch on web), connect again. Without it, skip the walk and say why.
   - `get_interactive_elements`, then walk the changed flow with `tap`, `enter_text`, `scroll_to`, `swipe` (`hold_duration` for drag-to-reorder), `press_back_button`. Check each step's result, including error states. Read form results from the listing (typed text, `checked` / `selected` on toggles and radios) instead of taking a screenshot for them.
   - System UI in the flow (permission dialog, date/file/photo picker, share sheet, WebView, notification): the listing warns when the app is not in front. On macOS or Linux, use the native lane: `native_connect` (`platform: android` or `ios`; iOS Simulator only), `native_wait_for` the dialog, `native_tap` it (e.g. `text: "Allow"`), `native_disconnect`, then carry on with the Flutter tools. On Windows the native lane isn't available: report that step as "not checked (native lane needs macOS/Linux)" and take one screenshot of it. A permission dialog shows only while the permission is undecided.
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
   - No device available (the script's exit 1): say so plainly, with its options. Don't claim the UI was checked.

Report as a short checklist with the real result of each step; a ✓ line names its proof (the count, the file), for example:
```
✓ analyze: no issues
✓ tests: 42 passed
✓ UI: login screen, screenshot docs/features/auth/shots/3-login.png
– UI: refund dialog not reached (Reach: tests only), golden test/features/orders/view/goldens/refund_dialog.png
✓ large text: no clipping · – dark mode: not supported, skipped
```
