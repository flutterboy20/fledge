---
paths:
  - "lib/**"
  - "test/**"
---

# Errors, logs and crash reporting

Nothing fails silently: every failure is caught where it happens, logged in debug, and reported to the crash tool when it's unexpected.

## try/catch
- Network calls: the network layer's error boundary is the try/catch (`network.md` › Errors). Repositories return a result; state holders `switch` on it.
- State holders: `state.md` › Errors says how a method that throws still ends in a failure state.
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
- `appLog('[Class.method] message')` from `core/debug/agent_log.dart`. It is a `debugPrint` wrapper that runs in debug and profile builds (release prints nothing), and the lines also reach Marionette `get_logs`. Never `print` or `developer.log`.
- Log: each state-holder public method (cubit, notifier, view model, controller) on start (with non-sensitive inputs), each repository call and its outcome (`-> Success` / `-> NetworkFailure`), every catch, and non-obvious branches (redirects, cache hits, retries).
- Prefix with `[Class.method]` so a log line points at its code.
- Never log tokens, passwords, auth headers, full user records, or other personal data.

## Crash reporting
- `reportError(e, s, reason: '[Class.method] what failed')` from `core/debug/error_reporter.dart` is the only place that talks to the crash tool (Crashlytics, Sentry or Datadog, whichever the project uses; see CLAUDE.md "Project notes"). Features never call the SDK directly.
- Report **unexpected** failures: `UnknownFailure`, server 5xx, parse errors, plugin/SDK errors, impossible states. Don't report **expected** ones (validation, 401, no network, timeouts, 4xx): `appLog` only.
- Uncaught errors are already reported from `bootstrap.dart`: `PlatformDispatcher.instance.onError` as fatal, `FlutterError.onError` as fatal for build/layout/paint errors and non-fatal for failed image loads and silent errors (`isFatalFlutterError`). The state library's observer (`AppBlocObserver`, a Riverpod `ProviderObserver`) reports non-fatal. Don't duplicate those.
- `reportError` logs too, so don't add an `appLog` next to it.
- Every report carries context: the keys from `setCrashContext` (`flavor` from `bootstrap.dart`, `route` from the router, add your own such as an anonymous `user_id` after login) and the last 30 `appLog` lines as breadcrumbs. Breadcrumbs are kept in release builds too, which is one more reason `appLog` messages never hold personal data.

## Nothing breaks the screen
A bug may still happen; the user must never see a broken or stuck screen because of it. Each layer is already wired; keep using them:
- **Widget build throws**: release and profile builds show `ErrorFallback` (`core/widgets/error_fallback.dart`) in place of that widget, and the rest of the screen keeps working. Debug keeps the red screen so you see the bug.
- **State method throws** outside a result: `state.md` › Errors (fledge default: `safeRun` for cubits). It reports and sets the failure state, so the screen never stays on loading.
- **Network images**: `AppNetworkImage`, never `Image.network` (hook-checked). It shows a placeholder while loading and a broken-image box on failure.
- **Unknown route or bad deep link**: a not-found page with a way home (`routing.md` › Errors).
- **Null and casts in UI/state code** (the `view` and `state` folders in `.claude/fledge.json`): no `!` and no hard `as Foo` (hook-checked). Handle null with `?.`, `??` or `if (x case final v?)`; cast with a pattern or `as Foo?`. Data you don't control is parsed in the repository, inside `guard()` or a try/catch.
