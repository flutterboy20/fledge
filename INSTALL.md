# Installing and using fledge

This guide covers three things: setting up a machine (Windows or macOS), starting a **new** Flutter app with fledge, and adding fledge to an **existing** Flutter app. The last part is a day-to-day cheat sheet.

fledge is a Claude Code plugin. It installs **per project** (`--scope project`), so it only loads inside the Flutter repos where you install it.

---

## 1. Set up your machine (once)

### 1.1 What you need on every OS

| Tool | Why | Check |
|---|---|---|
| Claude Code CLI | runs fledge | `claude --version` |
| Git + GitHub CLI (`gh`) | branches, PRs (`/fledge:pr`), access to the private repo | `gh auth status` |
| FVM (Flutter Version Management) | every fledge command and hook runs `fvm flutter` / `fvm dart` | `fvm --version` |
| A Flutter SDK installed through FVM, set as global default | the hooks and MCP servers need a default SDK | `fvm flutter --version` |
| Very Good CLI | app scaffold for `/fledge:new-app` | `very_good --version` |
| Marionette MCP + CLI | lets Claude drive the running app (verify, demo) | `marionette --version` |
| ffmpeg | `/fledge:demo` builds GIFs, grids and videos | `ffmpeg -version` |
| A device | Android emulator, iOS Simulator (macOS) or Chrome | `fvm flutter devices` |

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
5. **Devices**: Chrome works out of the box (`-d chrome`; flavors aren't supported on web). For Android, install Android Studio and create an emulator. iOS builds need a Mac.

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

### 1.4 Give Claude Code access to the private repo

fledge lives in a **private** GitHub repo (`flutterboy20/fledge`), so the machine must be signed in to an account that can read it:

```bash
gh auth login           # pick GitHub.com, and the account that has access
gh auth setup-git       # lets plain `git clone` over HTTPS use that login
```

### 1.5 Register the marketplaces (once per machine)

This only records where the plugins live. Nothing loads yet.

```bash
claude plugin marketplace add flutterboy20/fledge
claude plugin marketplace add flutter/agent-plugins
```

If the first command fails with an authentication error, use the SSH URL instead (needs an SSH key on your GitHub account):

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

There is no separate "adopt" command yet. `doctor` copies the rule files, settings and templates into an app, and a few steps are done by hand. Read 3.1 first: fledge's rules and checks assume its stack.

### 3.1 Check the fit

fledge's rules and automatic checks assume **Cubit/Bloc, freezed, Dio, go_router and get_it**. On that stack (or close to it) everything works as described. On another stack (Riverpod, Provider, GetX, http):
- the rule files in `.claude/rules/` describe patterns your app doesn't use, so edit them to match your app after step 3.4
- some automatic checks will flag normal code for your stack (for example `context.watch` is how Provider works). Mark those lines with `// fledge:allow <reason>`, or keep the plugin for planning, tickets, verify, demo and PRs and expect some noise from the edit checks.

### 3.2 Pin Flutter with FVM

Every fledge command and hook runs through FVM. In the app's root folder:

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

### 3.4 Bring in the rules, settings and templates

Inside Claude Code:

```
/fledge:doctor
```

It checks your machine and the app, then lists which fledge files are missing or different and asks before changing anything. Accept:
- `.claude/rules/*.md` (then edit them to match your app, see 3.1)
- `.claude/settings.json` permissions (blocks edits to generated files, asks before commit/push and anything that can wipe uncommitted work)
- `CLAUDE.md`: fill in the app name, description and "App settings" (dark mode supported or not)
- `.github/PULL_REQUEST_TEMPLATE.md` and `.gitattributes`

Decline core files you don't want (`lib/core/**`, `bootstrap.dart`). Your app's architecture stays yours. doctor never overwrites DI registrations or routes and never commits.

### 3.5 Let Claude see the running app (for verify and demo)

Add the debug-only Marionette binding:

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

Give important buttons and fields a key (`key: const Key('login_submit')`) so flows target them reliably. Custom tappable widgets must be registered in the Marionette configuration (https://marionette.leancode.co/docs/configure).

### 3.6 Finish

Append to `.gitignore`:

```
docs/**/demo/*.webm
.marionette/
docs/features/**/shots/*.tmp
```

Run `/fledge:verify` once to confirm everything is green, review the diff, and commit it yourself. From here, use the app exactly like a new fledge app (section 4).

---

## 4. Using fledge day to day

### The feature loop

| Step | Command | Session |
|---|---|---|
| Plan | `/fledge:plan-feature <feature>` | one session. Paste the ticket, your context, test cases, Figma links. Answer the questions (each has a recommended answer; "ok" accepts it). Pick the test types. Approve the task list. |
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

Claude starts it for you when needed. To start it yourself:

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

## 6. Troubleshooting

| Symptom | Fix |
|---|---|
| `fvm: command not found` inside hooks | FVM not on PATH for the shell Claude Code uses; open a new terminal after editing PATH |
| Marionette or Dart MCP server fails to start (Windows) | `%USERPROFILE%\fvm\default\bin\cache\dart-sdk\bin` missing from PATH |
| `marionette: command not found` | Pub global bin folder missing from PATH (Windows `%LOCALAPPDATA%\Pub\Cache\bin`, macOS `~/.pub-cache/bin`) |
| `marketplace add` asks for credentials or 404s | `gh auth login` with an account that can see `flutterboy20/fledge`, then `gh auth setup-git`; or use the SSH URL |
| Claude can't tap a widget | give it a `Key`, or register the custom widget in Marionette's configuration |
| `/fledge:demo` says ffmpeg not found | `winget install ffmpeg` / `brew install ffmpeg`, new terminal |
| Edit hook flags code that's right for your app | `// fledge:allow <reason>` on that line, or edit the matching `.claude/rules/` file |
