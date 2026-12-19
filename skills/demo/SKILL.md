---
name: demo
description: Make PR evidence for a feature or ticket - drive the running debug app through a scripted flow, screenshot every step, optionally record a video, and build a storyboard GIF + grid, before/after and design/built pairs, and a verified-steps log. Images are made by ffmpeg, not read by the model.
argument-hint: "<feature | ticket-slug> [--video]"
disable-model-invocation: true
---

# demo

Target: `$ARGUMENTS`. A feature uses `docs/features/<f>/demo/`; a ticket uses `docs/tickets/<slug>/demo/`. Script: `${CLAUDE_SKILL_DIR}/scripts/demo.dart` (run with `fvm dart`).

Commands are written with `fvm`: drop it when the app has no `.fvmrc`.

What it builds, all in the demo folder:
| File | What | In the PR |
|---|---|---|
| `storyboard.gif` | one captioned frame per step, loops | inline |
| `storyboard.png` | all steps in a grid (4 per row) | inline |
| `steps.md` | every command with its real result + app log check, written by the script | pasted as "Verified steps" |
| `pairs/*.png` | Before \| After, Design \| Built | inline |
| `flow.mp4`, `flow-preview.gif` (`--video`) | real recording of the run, trimmed | GIF inline, MP4 linked |
| `golden/*.png` | golden images of `Reach: tests only` screens (not walked) | inline, captioned |

## 1. Check
- The app has a Marionette binding (`MarionetteBinding` in `main`, debug builds only). None (usual in apps fledge didn't set up): demo drives the app through it, so offer to add it (`${CLAUDE_SKILL_DIR}/../../INSTALL.md` 3.5) with the user's OK, and stop until it's there.
- `ffmpeg -version` works, and `fvm dart pub global list` shows `marionette_cli` on the same version as the app's `marionette_flutter` (`pubspec.lock`; Marionette refuses a mismatch). Missing: `winget install ffmpeg` / `brew install ffmpeg`; `fvm dart pub global activate marionette_cli`. Versions differ: `${CLAUDE_SKILL_DIR}/../../INSTALL.md` 6. Stop until they do.
- App source imports `material_ui` / `cupertino_ui`: the binding needs its integration (INSTALL.md 3.5), or `get-interactive-elements` finds nothing to tap.
- Read the plan's goal and acceptance criteria (or the ticket). The flow shows those, in the order a user meets them: 3-8 steps.

## 2. Start the app fresh
Pick the device and start the development build in the background as `verify` step 5 says (`scripts/device.dart pick`, then `flutter run -d <id>`, `--flavor` only when the script says `flavor: true`) and read the `ws://…/ws` URI from its output. Launch with the flags of the flow's first screen's `Reach:` line, as `verify` step 5 says: `open <path>` adds `START_ROUTE`, a `· data` part adds `USE_MOCK_API=true` (and `MOCK_SCENARIO`) for this launch only. **Fresh launch every time**: state left from an earlier run makes the captions lie (Marionette's `hot-restart` doesn't reset state on web).
Screens with `Reach: tests only` stay out of the flow: copy their golden images to `<demo dir>/golden/<screen>.png` (the `pr` skill shows them). No golden image: say so; the screen is on the loop's "Check by hand" list.

## 3. Write `flow.json`
Find the keys once: `marionette --uri <ws> get-interactive-elements` (or the MCP tool). Prefer `--key`; use `--text` only for widgets without a key, and suggest adding a `ValueKey`.
```json
{
  "title": "Login: happy path and wrong password",
  "pause": 0.8,
  "steps": [
    { "caption": "Login screen", "do": [["set-device-config", "--reset", "--platform-brightness", "light"]] },
    { "caption": "Wrong password shows an error", "do": [["enter-text", "--key", "login_email", "--input", "demo@example.com"], ["enter-text", "--key", "login_password", "--input", "wrong"], ["tap", "--key", "login_submit"]] },
    { "caption": "Correct password opens home", "do": [["enter-text", "--key", "login_password", "--input", "demo-pass"], ["tap", "--key", "login_submit"]] },
    { "caption": "Large text (1.5x)", "do": [["set-device-config", "--text-scale", "1.5"]] },
    { "caption": "Reset", "do": [["set-device-config", "--reset"]], "shot": false }
  ]
}
```
- Each step runs its `do` commands (any Marionette CLI command: `tap`, `enter-text`, `scroll-to`, `swipe`, `press-back-button`, `set-device-config`, ...), waits `pause` seconds, then screenshots. `"shot": false` skips the screenshot. Drag-to-reorder: `["swipe", "--key", "item_1", "--direction", "down", "--hold-duration", "600"]` (ms held before the drag).
- Step screenshots show only the Flutter view: a permission dialog or system picker won't appear in them. Start from a state past them (permission already granted), or leave that part to `verify`.
- Step 1 sets the starting look (`--reset`, light mode) so every run looks the same.
- Only demo data: the mock API fixtures or a test account from the project's seed files. Never a real password or real personal data; the screenshots go into the repo.
- Dark mode and large text: add steps only if CLAUDE.md "App settings" says supported.

## 4. Run
```
fvm dart "${CLAUDE_SKILL_DIR}/scripts/demo.dart" run <demo dir>/flow.json --uri <ws> [--video]
```
- Exit 0 = every command passed. Exit 1 = a command failed: read `steps.md`, fix the flow (wrong key, missing pause) or the app (`debug` skill), relaunch fresh, rerun.
- `--video`: the recorder runs for an estimated time, then the video is cut to the real flow length (on Windows the CLI can't be stopped early, so the run takes a few seconds longer than the flow).
- Look at `storyboard.png` once with Read. Check each caption matches its frame. A wrong frame is a failed demo, not a detail.

## 5. Pairs (when they apply)
```
fvm dart "${CLAUDE_SKILL_DIR}/scripts/demo.dart" pair <left.png> <right.png> <demo dir>/pairs/<name>.png --labels "Before,After"
```
- Bug or design ticket: `before.png` (saved before the fix by the `ticket` skill) | the matching new step shot.
- Screen with a Figma frame: `docs/design/<slug>.png` | built shot, labels `Design,Built` (`figma-frames` skill).
Look at each pair once.

## 6. Finish
- `steps.md` must show no ✗ and "no exceptions" in the app log line. Otherwise it's not PR evidence yet.
- Sizes: the script warns above 10 MB (GitHub won't show it inline). Fewer steps or a shorter video.
- `flow.webm` is the raw recording; it's gitignored. Commit the rest with the code.
- Don't commit. Tell the user the folder and suggest `/fledge:pr`, which embeds these files.
- Stop the `flutter run` you started.

`steps.md` is written by the script from each command's real exit code and output, never by the model. Rerunning a demo replaces it.
