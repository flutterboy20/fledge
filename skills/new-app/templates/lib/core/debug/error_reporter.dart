import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:{{PACKAGE}}/core/debug/agent_log.dart';
import 'package:{{PACKAGE}}/core/debug/breadcrumbs.dart';

final _crashContext = <String, String>{};

/// Keys every later crash report carries: `flavor` (set in `bootstrap.dart`),
/// `route` (set by the router), and anything else that helps place a crash,
/// such as an anonymous `user_id`. Never personal data (names, emails,
/// phone numbers) or tokens.
void setCrashContext(String key, String value) => _crashContext[key] = value;

@visibleForTesting
Map<String, String> get crashContext => Map.unmodifiable(_crashContext);

/// The only place that sends errors to the crash tool (Crashlytics, Sentry or
/// Datadog). Features call this, never the SDK. Rules: `.claude/rules/errors.md`.
///
/// Debug builds (and tests) only log. Other builds also report, with the
/// [setCrashContext] keys and the last `appLog` lines (breadcrumbs).
void reportError(
  Object error,
  StackTrace stackTrace, {
  required String reason,
  bool fatal = false,
}) {
  appLog(
    '${fatal ? '[FATAL] ' : ''}$reason',
    error: error,
    stackTrace: stackTrace,
  );
  if (kDebugMode) return;
  unawaited(
    _send(
      error,
      stackTrace,
      reason: reason,
      fatal: fatal,
      keys: Map.of(_crashContext),
      breadcrumbs: breadcrumbs,
    ).catchError(
      (Object _) {}, // The reporter must never crash the app.
    ),
  );
}

/// Whether an error from `FlutterError.onError` counts as a crash. Build,
/// layout and paint errors do (the user saw something break). Failed image
/// loads and errors Flutter marks `silent` don't: they would inflate the
/// crash rate without the user noticing anything.
bool isFatalFlutterError(FlutterErrorDetails details) =>
    !details.silent && details.library != 'image resource service';

Future<void> _send(
  Object error,
  StackTrace stackTrace, {
  required String reason,
  required bool fatal,
  required Map<String, String> keys,
  required List<String> breadcrumbs,
}) async {
  // CRASH_TOOL: no crash tool set up yet (reportError only logs).
  // `/fledge:new-app` step 7 puts the SDK call here, for example:
  //   Crashlytics:
  //     final crashlytics = FirebaseCrashlytics.instance;
  //     for (final key in keys.entries) {
  //       await crashlytics.setCustomKey(key.key, key.value);
  //     }
  //     await crashlytics.recordError(error, stackTrace,
  //         reason: reason, fatal: fatal, information: breadcrumbs);
  //   Sentry:
  //     await Sentry.captureException(error, stackTrace: stackTrace,
  //         withScope: (scope) async {
  //       scope.level = fatal ? SentryLevel.fatal : SentryLevel.error;
  //       await scope.setContexts('app', {...keys, 'reason': reason});
  //       for (final line in breadcrumbs) {
  //         await scope.addBreadcrumb(Breadcrumb(message: line));
  //       }
  //     });
  //   Datadog:
  //     DatadogSdk.instance.rum?.addErrorInfo(reason, RumErrorSource.source,
  //         stackTrace: stackTrace,
  //         attributes: {...keys, 'breadcrumbs': breadcrumbs.join('\n')});
}
