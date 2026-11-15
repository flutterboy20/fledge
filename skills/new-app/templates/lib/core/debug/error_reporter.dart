import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:{{PACKAGE}}/core/debug/agent_log.dart';

/// The only place that sends errors to the crash tool (Crashlytics, Sentry or
/// Datadog). Features call this, never the SDK. Rules: `.claude/rules/errors.md`.
///
/// Debug builds (and tests) only log. Other builds also report.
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
    _send(error, stackTrace, reason: reason, fatal: fatal).catchError(
      (Object _) {}, // The reporter must never crash the app.
    ),
  );
}

Future<void> _send(
  Object error,
  StackTrace stackTrace, {
  required String reason,
  required bool fatal,
}) async {
  // CRASH_TOOL: no crash tool set up yet (reportError only logs).
  // `/fledge:new-app` step 7 puts the SDK call here, for example:
  //   Crashlytics: FirebaseCrashlytics.instance.recordError(
  //       error, stackTrace, reason: reason, fatal: fatal);
  //   Sentry: Sentry.captureException(error, stackTrace: stackTrace);
  //   Datadog: DatadogSdk.instance.rum?.addErrorInfo(
  //       reason, RumErrorSource.source, stackTrace: stackTrace);
}
