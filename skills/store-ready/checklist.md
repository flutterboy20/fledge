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
- [ ] Builds: `fvm flutter build appbundle --flavor production -t lib/main_production.dart --dart-define-from-file=env/production.json`

## iOS build (needs macOS or a cloud Mac such as Codemagic)
- [ ] Bundle id, team, signing set in Xcode for the production flavor
- [ ] Every `NS...UsageDescription` in `Info.plist` matches a real permission use
- [ ] Privacy manifest (`PrivacyInfo.xcprivacy`) present when required by the SDKs used

## Code and config
- [ ] `env/production.json` points to the production API
- [ ] No secrets in `env/*.json` or source (they ship in the binary)
- [ ] Dio logging off outside development; no `print`/debug output
- [ ] `MarionetteBinding` initialized only under `kDebugMode`
- [ ] Crashlytics initialized for production; a test crash reached the Firebase console
- [ ] `fvm flutter analyze` clean, `fvm flutter test` green

## Store listing and policy
- [ ] Privacy policy URL (public, matches what the app collects)
- [ ] Play Data safety form and App Store privacy labels match actual data use (Crashlytics counts)
- [ ] Content rating questionnaire done
- [ ] Short + full description, category, contact email
- [ ] If the app has accounts: in-app account deletion path, and a test account for reviewers
