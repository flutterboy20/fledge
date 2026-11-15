---
paths:
  - "lib/**"
  - "test/**"
---

# Errors, logs and crash reporting

Nothing fails silently: every failure is caught where it happens, logged in debug, and reported to the crash tool when it's unexpected.

## try/catch
- Network calls: `guard()` in `core/network/api_guard.dart` is the try/catch. Repositories wrap every call in it; cubits `switch` on the `Result`.
- Everything else that can throw gets a try/catch at its boundary, in the repository or service that owns it: plugins and platform channels (secure storage, shared prefs, camera, file picker, permissions), parsing data you don't control (JSON, dates, numbers, `Uri.parse`), file IO, third-party SDK calls. Convert the error to a `Failure` (or a safe default) right there.
- Always `catch (e, s)`. Catch the specific type first (`on PlatformException catch (e, s)`, `on FormatException catch (e, s)`), then `on Object catch (e, s)` if needed.
- Never an empty or silent catch (`catch (_) {}`): every catch logs, and reports when unexpected.
- No try/catch in widgets; the UI shows the failure state. Don't wrap code that can't throw.

```dart
Future<Result<Settings>> load() async {
  try {
    final raw = _prefs.getString('settings');
    if (raw == null) return const Success(Settings.defaults);
    return Success(Settings.fromJson(jsonDecode(raw) as Map<String, dynamic>));
  } on FormatException catch (e, s) {
    reportError(e, s, reason: '[SettingsRepository.load] bad stored JSON');
    return const Failure(UnknownFailure());
  }
}
```

## Debug logs
- `appLog('[Class.method] message')` from `core/debug/agent_log.dart`. It is a `debugPrint` wrapper that runs in debug builds only (release prints nothing), and the lines also reach Marionette `get_logs`. Never `print` or `developer.log`.
- Log: each cubit public method on start (with non-sensitive inputs), each repository call and its outcome (`-> Success` / `-> NetworkFailure`), every catch, and non-obvious branches (redirects, cache hits, retries).
- Prefix with `[Class.method]` so a log line points at its code.
- Never log tokens, passwords, auth headers, full user records, or other personal data.

## Crash reporting
- `reportError(e, s, reason: '[Class.method] what failed')` from `core/debug/error_reporter.dart` is the only place that talks to the crash tool (Crashlytics, Sentry or Datadog, whichever the project uses; see CLAUDE.md "Project notes"). Features never call the SDK directly.
- Report **unexpected** failures: `UnknownFailure`, server 5xx, parse errors, plugin/SDK errors, impossible states. Don't report **expected** ones (validation, 401, no network, timeouts, 4xx): `appLog` only.
- Uncaught errors are already reported as fatal from `bootstrap.dart` (`FlutterError.onError`, `PlatformDispatcher.instance.onError`); `AppBlocObserver.onError` reports non-fatal. Don't duplicate those.
- `reportError` logs too, so don't add an `appLog` next to it.
