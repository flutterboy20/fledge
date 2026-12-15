# Installing and using fledge

This guide covers three things: setting up a machine (Windows or macOS), starting a **new** Flutter app with fledge, and adding fledge to an **existing** Flutter app, with or without its guardrails (3.7: skills only). The last part is a day-to-day cheat sheet.

fledge is a Claude Code plugin. It installs **per project** (`--scope project`), so it only loads inside the Flutter repos where you install it.

---

## 1. Set up your machine (once)

### 1.1 What you need on every OS

| Tool | Why | Check |
|---|---|---|
| Claude Code CLI | runs fledge | `claude --version` |
| Git + GitHub CLI (`gh`) | branches, PRs (`/fledge:pr`) | `gh auth status` |
| A Flutter SDK, with `dart` on PATH | the hooks and MCP servers start plain `dart` | `dart --version` |
| FVM (Flutter Version Management), recommended | apps with a `.fvmrc` run every fledge command and hook on their pinned version; `/fledge:new-app` pins one. Without FVM, fledge uses `flutter` / `dart` from PATH | `fvm --version` |
| Very Good CLI | app scaffold for `/fledge:new-app` | `very_good --version` |
| Marionette MCP + CLI, 1.0 or newer | lets Claude drive the running app (verify, demo). Must be the same version as the app's `marionette_flutter`, or `connect` refuses | `dart pub global list` |
| ffmpeg | `/fledge:demo` builds GIFs, grids and videos | `ffmpeg -version` |
| A device | a phone, Android emulator, iOS Simulator (macOS) or Chrome, for a platform the app has. fledge picks one and boots an emulator when nothing is connected | `fvm flutter devices` |

Install Claude Code if you don't have it: `npm install -g @anthropic-ai/claude-code` (needs Node.js 18+), then run `claude` once and sign in.

### 1.2 Windows

Run these in PowerShell.

1. **FVM and a Flutter SDK**
   ```powershell
   choco install fvm          # or: dart pub global activate fvm
   fvm install stable
   fvm global stable          # creates %USERPROFILE%\fvm\default
   ```
2. **PATH** (System Properties → Environment Variables → user `Path`), add all three, then open a new terminal:
   - `%USERPROFILE%\fvm\default\bin`
   - `%USERPROFILE%\fvm\default\bin\cache\dart-sdk\bin`  (holds the real `dart.exe`; MCP servers can't start `dart.bat`)
   - `%LOCALAPPDATA%\Pub\Cache\bin`  (global Dart tools: `very_good`, `marionette`)
3. **Global Dart tools**
   ```powershell
   fvm dart pub global activate very_good_cli
   fvm dart pub global activate marionette_mcp
   fvm dart pub global activate marionette_cli
   ```
4. **ffmpeg and GitHub CLI**
   ```powershell
   winget install ffmpeg
   winget install GitHub.cli
   ```
5. **Devices**: Chrome works out of the box for apps with web (flavors aren't supported on web). For Android, install Android Studio and create an emulator in Device Manager: fledge boots it by itself when nothing else is connected. An Android phone: turn on USB debugging (Settings > About phone, tap Build number 7 times, then Developer options), plug it in and tap **Allow** on the phone once. iOS builds need a Mac.

### 1.3 macOS

Run these in Terminal (zsh).

1. **Homebrew** (skip if `brew --version` works): see https://brew.sh
2. **FVM and a Flutter SDK**
   ```bash
   brew tap leoafarias/fvm
   brew install fvm
   fvm install stable
   fvm global stable          # creates ~/fvm/default
   ```
3. **PATH**: add to `~/.zshrc`, then `source ~/.zshrc`:
   ```bash
   export PATH="$HOME/fvm/default/bin:$HOME/.pub-cache/bin:$PATH"
   ```
   On macOS the `dart` in `~/fvm/default/bin` is a shell script that MCP servers can start, so no extra `dart-sdk/bin` entry is needed.
4. **Global Dart tools**
   ```bash
   fvm dart pub global activate very_good_cli
   fvm dart pub global activate marionette_mcp
   fvm dart pub global activate marionette_cli
   ```
5. **ffmpeg and GitHub CLI**
   ```bash
   brew install ffmpeg gh
   ```
6. **iOS toolchain** (only if you build for iOS):
   ```bash
   xcode-select --install                      # command line tools
   # Install Xcode from the App Store, open it once, then:
   sudo xcodebuild -license accept
   sudo xcodebuild -runFirstLaunch
   brew install cocoapods
   open -a Simulator                           # boots an iOS Simulator
   fvm flutter doctor                          # everything for iOS should be ✓
   ```
7. **Android** (optional): install Android Studio, create an emulator, run `fvm flutter doctor --android-licenses`.

macOS differences you'll notice:
- `/fledge:release` can build both the Android bundle and the iOS `ipa`. On Windows it builds Android only.
- `/fledge:demo --video` stops the recording the moment the flow ends. On Windows it records for an estimated time and trims afterwards, so a run takes a few seconds longer.
- `/fledge:debrief` opens its HTML with `open` instead of `start`.

### 1.4 Sign in to GitHub (for `/fledge:pr`)

fledge itself is a public GitHub repo (`flutterboy20/fledge`), so installing it needs no login. `/fledge:pr` opens pull requests on **your** app's repo, so sign in once:

```bash
gh auth login           # pick GitHub.com
gh auth setup-git       # lets plain `git clone` over HTTPS use that login
```

### 1.5 Register the marketplaces (once per machine)

This only records where the plugins live. Nothing loads yet.

```bash
claude plugin marketplace add flutterboy20/fledge
claude plugin marketplace add flutter/agent-plugins
```

If the first command fails (for example HTTPS is blocked on your network), use the SSH URL instead (needs an SSH key on your GitHub account):

```bash
claude plugin marketplace add git@github.com:flutterboy20/fledge.git
```

---

## 2. Start a new Flutter app with fledge

1. Open a terminal in the folder where your apps live (the new app is created in a subfolder), and install both plugins there:
   ```bash
   claude plugin install fledge@fledge --scope project
   claude plugin install dart-flutter@dart-flutter --scope project
   ```
2. Start Claude Code in that folder: `claude`
3. Run:
   ```
   /fledge:new-app my_app
   ```
   It checks your tools, creates the app with Very Good CLI (flavors: development, staging, production), adds the stack (Cubit/Bloc, freezed, Dio, go_router, get_it), copies the core code, the 7 rule files, `CLAUDE.md`, the permission guards, CI and the PR template, sets up crash reporting, then runs analyze and the tests. It asks you a few questions on the way (app description, dark mode, crash tool).
4. Restart Claude Code **inside** the new app folder (`cd my_app && claude`). The plugins are installed there at project scope.
5. Commit the scaffold yourself after a look (`git add -A && git commit -m "chore: scaffold with fledge"`). fledge never commits on its own.
6. Plan your first feature: `/fledge:plan-feature login`. See section 4.

---

## 3. Add fledge to an existing Flutter app

Install the plugins, then run `/fledge:adapt` once. It reads your app, and fledge works with **your** stack from then on. Your code isn't migrated or rewritten.

### 3.1 What adapt fits to

adapt detects your state management, router, HTTP client, DI, models and folders, shows what it found with the evidence, and asks you to confirm. Then it writes `.claude/fledge.json` (the stack profile) and builds the rules, `CLAUDE.md` and the edit checks around it.

| Area | Ready-made rules | Anything else |
|---|---|---|
| State | Cubit/Bloc, Riverpod, Provider (ChangeNotifier), GetX | MobX, setState, home-grown: rules written from your own code |
| Router | go_router, auto_route, Navigator | beamer, GetX routing, others: written from your code |
| Network | Dio, http | chopper, retrofit, GraphQL: written from your code |

fledge's conventions carry over in your stack's terms: read state by wrapping the smallest widget (`BlocSelector`, `ref.watch(...select)`, `Selector`, `Obx`), nothing fails silently, no navigation inside state holders, tests you choose per feature. Edit checks that don't fit your stack are off (Provider's `context.watch` is fine in a Provider app), and adapt asks before turning off a check that would flag lots of your existing code.

Until you run adapt, fledge is in skills-only mode (3.7): its hooks are off, and a session in the app starts with a one-line reminder.

### 3.2 Pin Flutter with FVM

Optional, recommended. With a `.fvmrc`, every fledge command and hook uses the pinned version; without one, fledge uses `flutter` / `dart` from PATH. In the app's root folder:

```bash
fvm use <the Flutter version the app builds with>   # creates .fvmrc
fvm flutter pub get
fvm flutter analyze && fvm flutter test             # know your starting point
```

Commit `.fvmrc` (and add `.fvm/` to `.gitignore`).

### 3.3 Install the plugins in the app

```bash
cd path/to/your_app
claude plugin install fledge@fledge --scope project
claude plugin install dart-flutter@dart-flutter --scope project
claude
```

### 3.4 Fit fledge to the app

Inside Claude Code:

```
/fledge:adapt
```

1. It shows a table: what it detected, the evidence, and which rules it will use. Correct any row in one reply. If your app is mid-migration (say Provider → Riverpod), it asks which one new code should use.
2. It asks whether to add the small pieces fledge's rules rely on that your app lacks: a debug-only log function and one crash-report wrapper (`appLog`, `reportError`), a safe network image widget, and the Marionette binding (3.5). They don't touch your state, routing or networking. It also asks whether to turn on fledge's hooks (default: yes; no writes `"mode": "skills"`, see 3.7).
3. It writes `.claude/fledge.json`, `.claude/rules/` (your own rule files are kept), `CLAUDE.md` (an existing one is kept; fledge's blocks are added under it), `.claude/settings.json` permissions and `.gitignore` lines.
4. Dry run: it runs the edit checks over your whole app and shows counts per check, then records your analyze and test results as the starting point. It fixes nothing in your existing code.

Review the diff and commit it yourself. `/fledge:adapt --check-only` shows what it would detect without changing anything. Changed a library later? Run `/fledge:adapt` again; it shows only what changed.

### 3.5 Let Claude see the running app (for verify and demo)

adapt adds this when you say yes in 3.4. By hand: add the debug-only Marionette binding:

```bash
fvm flutter pub add marionette_flutter
```

In your `main.dart` (or wherever `runApp` is called):

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:marionette_flutter/marionette_flutter.dart';

void main() {
  if (kDebugMode) {
    MarionetteBinding.ensureInitialized(); // debug builds only
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  const app = MyApp();
  // MarionetteDeviceConfig lets Claude switch text scale and dark mode.
  runApp(kDebugMode ? const MarionetteDeviceConfig(child: app) : app);
}
```

**App on `material_ui` / `cupertino_ui`** (newer Flutter: the app's source imports `package:material_ui/...` or `package:cupertino_ui/...` instead of `package:flutter/material.dart`): Marionette can't see those widgets without its integration package. Check the source imports, not `pubspec.lock` (material_ui loads cupertino_ui; that needs nothing). Needs Flutter 3.44+.

```bash
fvm flutter pub add marionette_material    # source imports material_ui
fvm flutter pub add marionette_cupertino   # source imports cupertino_ui itself
```

```dart
import 'package:marionette_material/marionette_material.dart';

MarionetteBinding.ensureInitialized(
  const MarionetteConfiguration().withMaterialUi(), // .withCupertinoUi() too when both
);
```

**App already has its own binding** (Sentry and some other SDKs make one): `MarionetteBinding.ensureInitialized()` throws. Mix Marionette into that binding instead, last in the `with` list, still under `kDebugMode`:

```dart
class AppBinding extends WidgetsFlutterBinding
    with OtherBindingMixin, MarionetteBindingMixin {
  AppBinding(this.configuration);
  @override
  final MarionetteConfiguration configuration;
}

// in main(), debug builds only:
MarionetteBindingMixin.ensureInitialized(
  () => AppBinding(const MarionetteConfiguration()),
);
```

Keep `marionette_flutter` (and `marionette_material` / `marionette_cupertino`) on the same version as the global `marionette_mcp` / `marionette_cli` (`dart pub global list`): `connect` refuses any mismatch. Upgrade them together.

Give important buttons and fields a key (`key: const Key('login_submit')`) so flows target them reliably; an icon-only button needs a key or a `tooltip` (Marionette drops icon glyphs from its listing). Custom tappable widgets must be registered in the Marionette configuration (https://marionette.leancode.co/docs/configure).

### 3.6 Finish

adapt appends these to `.gitignore` (check they're there):

```
docs/**/demo/*.webm
.marionette/
docs/features/**/shots/*.tmp
```

Run `/fledge:verify` once to confirm everything is green, review the diff, and commit it yourself. From here, use the app exactly like a new fledge app (section 4).

### 3.7 Skills only (no hooks, no rules)

Want fledge's skills without its guardrails, on any stack? Install the plugins (3.3) and skip adapt. Without `.claude/fledge.json`, fledge is in **skills-only mode**:

- The edit and stop hooks do nothing: no auto-format, rule checks, test gate or commit-message reminder.
- The skills follow your app's own code (they read neighbouring files where there are no `.claude/rules/`): `debug`, `verify`, `figma-frames`, `ticket`, `plan-feature`, `next-task`, `debrief`, `store-ready`, `release`, `demo`, `pr`, and the `flutter-reviewer` and `test-writer` agents.
- FVM is optional. `verify` and `demo` need the Marionette binding (3.5) for the in-app part; they say so when it's missing and offer to add it.
- Each session starts with a one-line reminder that the hooks are off.

Turn the guardrails on any time with `/fledge:adapt`. Adapted already but want the hooks off? Set `"mode": "skills"` in `.claude/fledge.json`; `"full"` turns them back on.

---

## 4. Using fledge day to day

### The feature loop

| Step | Command | Session |
|---|---|---|
| Plan | `/fledge:plan-feature <feature>` | one session. Paste the ticket, your context, test cases, Figma links. Pick Quick or Deep (or pass `--deep`), then answer the questions (each has a recommended answer; "ok" accepts it). Pick the test types. Approve the task list. |
| Build | `/fledge:next-task <feature>` | **a fresh session per task** (`/clear` or a new `claude`). It builds one task test-first, verifies, writes a handoff note and leaves the diff uncommitted. |
| Review | your IDE | read the diff in the order of the review guide it prints, then commit (or tell Claude to, with the suggested message). Repeat Build. |
| Show it | `/fledge:demo <feature> [--video]` | replays the flow in the running app; builds storyboard GIF, grid, pairs, video and `steps.md`. |
| PR | `/fledge:pr <feature>` | writes the description with the demo media, asks before pushing and opening the PR. |
| Summary | `/fledge:debrief <feature>` | one-page HTML of what was built and why. |

Plan files live in `docs/features/<feature>/` (`_plan.md`, `_tasks.md`, `_tracker.md`); one branch per feature (`feat/<feature>`).

### Small work

`/fledge:ticket <rough description, or paste the ticket>`: a bug, a design tweak or an enhancement without the planning files. It saves before/after screenshots for UI changes. If the work turns out big, it offers to switch to `plan-feature`.

### Helpers Claude may use on its own

- `verify`: format, analyze, tests, then the changed flow in the running app (screenshots, large text, dark mode).
- `debug`: root cause before any fix; stops after three failed attempts and asks you.
- `figma-frames`: any figma.com link, in any message or skill. Frames are cached in `docs/design/` and fetched once. Needs your Figma MCP connected in Claude Code.

You can also call them yourself: `/fledge:verify`, `/fledge:debug <what's wrong>`.

### Release

1. `/fledge:store-ready android` (or `ios` on a Mac): audit table, fixes only with your OK.
2. `/fledge:release minor`: version bump, changelog, obfuscated build, symbol upload, tag. It asks before every commit, push and upload.

### Health check

`/fledge:doctor` any time something feels off, and after every fledge update (it syncs the app's copied rules with the new templates and keeps your own lines). `/fledge:doctor --check-only` reports without changing anything.

### Running the app for verify and demo

Claude starts it for you when needed, on the device `scripts/device.dart` picks: only platforms the app has folders for (an android+ios app never falls back to Chrome), in this order: a phone, a running emulator or simulator, Chrome, then it boots an emulator. A feature's plan has a `Run on:` line (asked once in `plan-feature`) that sets the order for its build sessions; `/fledge:next-task <f> --on web` overrides it for one session. Outside a plan, `run.prefer` in `.claude/fledge.json` does (optional). See what it would pick:

```bash
fvm dart <fledge>/scripts/device.dart check
```

To start the app yourself:

```bash
# Android emulator or iOS Simulator
fvm flutter run --flavor development -t lib/main_development.dart --dart-define-from-file=env/development.json
# Chrome (no flavors on web)
fvm flutter run -d chrome -t lib/main_development.dart --dart-define-from-file=env/development.json
```

For a demo, use a fresh launch: state left over from earlier taps makes the captions wrong.

---

## 5. Updating fledge

Plugins are installed as snapshots and update by version number.

```bash
claude plugin marketplace update fledge
claude plugin update fledge@fledge      # run inside each app
```

Restart Claude Code, then run `/fledge:doctor` in each app to pull in rule and template changes.

Coming from fledge 0.4 or older: run `/fledge:adapt` once first (from 0.6 the hooks stay off in those apps until you do). Those apps have no stack profile yet; adapt detects the Cubit/Dio stack, writes the profile and moves the rules to the new layout (`state.md`, `routing.md`, `network.md`), keeping your own lines.

## 6. Troubleshooting

| Symptom | Fix |
|---|---|
| `dart: command not found` inside hooks | `dart` not on PATH for the shell Claude Code uses (Flutter's `bin` folder; with FVM `%USERPROFILE%\fvm\default\bin` / `~/fvm/default/bin`); open a new terminal after editing PATH |
| No format or checks after edits | Skills-only mode: no `.claude/fledge.json`, or its `"mode"` isn't `"full"`. Run `/fledge:adapt`, or set `"mode": "full"` |
| Marionette or Dart MCP server fails to start (Windows) | `%USERPROFILE%\fvm\default\bin\cache\dart-sdk\bin` missing from PATH |
| `marionette: command not found` | Pub global bin folder missing from PATH (Windows `%LOCALAPPDATA%\Pub\Cache\bin`, macOS `~/.pub-cache/bin`) |
| `marketplace add` asks for credentials or fails | check the name is exactly `flutterboy20/fledge`; or use the SSH URL; behind a proxy, `gh auth login` then `gh auth setup-git` |
| Claude can't tap a widget | give it a `Key`, or register the custom widget in Marionette's configuration |
| Marionette `connect` says "Version mismatch" | the app's `marionette_flutter` and the global `marionette_mcp` / `marionette_cli` differ. Upgrade the older side: `fvm flutter pub upgrade --major-versions marionette_flutter` (plus `marionette_material` / `marionette_cupertino`), or `fvm dart pub global activate marionette_mcp` and `marionette_cli`. Restart the Claude session after activating |
| Marionette lists no buttons or fields, or reports a missing UI integration | the app uses `material_ui` / `cupertino_ui` without `marionette_material` / `marionette_cupertino` (3.5) |
| `MarionetteBinding.ensureInitialized` throws: another binding came first | use `MarionetteBindingMixin` in that binding (3.5) |
| Permission dialog, system picker or WebView in the flow | Marionette's native lane drives them, on macOS and Linux only (Android via adb, iOS Simulator via WebDriverAgent: https://marionette.leancode.co/docs/native). On Windows `verify` reports that step as not checked |
| `/fledge:demo` says ffmpeg not found | `winget install ffmpeg` / `brew install ffmpeg`, new terminal |
| Edit hook flags code that's right for your app | `// fledge:allow <reason>` on that line; for a whole check, add its id (shown in `[brackets]` after the message) to `checksOff` in `.claude/fledge.json`. Wrong stack detected: `/fledge:adapt` |
| Session starts with "not set up for this app yet" | `/fledge:adapt` |
