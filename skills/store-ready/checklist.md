# Store readiness checklist

Check each item against the actual project files. Store requirements change: when a rule depends on a current number (target API level, screenshot sizes), confirm it in the official docs before reporting.

## Identity
- [ ] Application id / bundle id is final (no `com.example`), different per flavor if flavors ship side by side
- [ ] App name per flavor (`android/app/src/<flavor>/res/values/strings.xml` or flavor config; iOS display name)
- [ ] `version: x.y.z+build` in `pubspec.yaml`; build number higher than the last upload

## Visual assets
- [ ] App icon via `flutter_launcher_icons` (config in `pubspec.yaml` or `flutter_launcher_icons.yaml`), adaptive icon on Android
- [ ] Splash via `flutter_native_splash`, light and dark
- [ ] Play: 512×512 icon, 1024×500 feature graphic, 2-8 phone screenshots
- [ ] App Store: screenshots for the required device sizes

## Android build
- [ ] Upload keystore exists outside the repo; `android/key.properties` is git-ignored; `signingConfigs.release` reads it
- [ ] `targetSdk` meets the current Google Play requirement
- [ ] Release build is minified (R8) and runs correctly on a real device
- [ ] `AndroidManifest.xml` permissions: each one is used and justified; no leftover debug permissions
- [ ] `android:usesCleartextTraffic` not enabled for production
- [ ] Builds: `fvm flutter build appbundle --flavor production -t lib/main_production.dart --dart-define-from-file=env/production.json` (no flavors: drop `--flavor` and `-t`)

## iOS build (needs macOS or a cloud Mac such as Codemagic)
- [ ] Bundle id, team, signing set in Xcode for the production flavor
- [ ] Every `NS...UsageDescription` in `Info.plist` matches a real permission use
- [ ] Privacy manifest (`PrivacyInfo.xcprivacy`) present when required by the SDKs used

## Code and config
- [ ] Production config points to the production API (`env/production.json` in fledge apps)
- [ ] No secrets in `env/*.json` or source (they ship in the binary)
- [ ] Dio logging off outside development; no `print`/debug output
- [ ] `MarionetteBinding` (if the app has one) initialized only under `!kReleaseMode` (or `kDebugMode`), so release builds never start it
- [ ] Crash tool (Crashlytics / Sentry / Datadog) initialized for production (fledge apps: wired into `reportError` `_send`); a test error reached its console with the `flavor` and `route` keys and breadcrumbs
- [ ] Web build (if any) uses a crash tool that supports web (Crashlytics doesn't)
- [ ] *(fledge)* `bootstrap.dart` still sets `ErrorWidget.builder = errorFallbackBuilder` outside debug; every async cubit method uses `safeRun`; `check.dart --strict` finds no `!`, hard `as` or `Image.network` in views/cubits
- [ ] No empty `catch` blocks; catches log and report (per `.claude/rules/errors.md` when the app has it)
- [ ] *(fledge)* `USE_MOCK_API` absent or false in `env/staging.json` and `env/production.json`
- [ ] `fvm flutter analyze` clean, `fvm flutter test` green

## Security basics (OWASP MASVS, short)
- [ ] Release builds use `--obfuscate --split-debug-info` and symbols are uploaded to the crash tool (`/fledge:release`)
- [ ] Tokens only in secure storage (`TokenStorage` in fledge apps); nothing sensitive in `shared_preferences` or files
- [ ] HTTPS only: every base URL (`env/*.json` in fledge apps) is `https://`; no cleartext exceptions in `network_security_config.xml` / ATS
- [ ] No tokens, passwords or personal data in logs (debug logs stay out of release builds; crash-report reasons carry no personal data)
- [ ] `android:allowBackup="false"` (or backup rules that exclude secure data); `android:debuggable` not set
- [ ] Exported Android components (`android:exported="true"`) are only the ones that must be; deep links validated before navigating
- [ ] Business rules and secrets live on the server, not in the app

## Store listing and policy
- [ ] Privacy policy URL (public, matches what the app collects)
- [ ] Play Data safety form and App Store privacy labels match actual data use (the crash tool counts)
- [ ] Content rating questionnaire done
- [ ] Short + full description, category, contact email
- [ ] If the app has accounts: in-app account deletion path, and a test account for reviewers
