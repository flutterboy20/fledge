import 'package:flutter/foundation.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:{{PACKAGE}}/core/debug/breadcrumbs.dart';

/// Debug- and profile-only sink that lets AI agents read app logs through
/// Marionette (`get_logs`). Wired up in `bootstrap.dart`: every `print` in
/// the app zone, including `debugPrint`, lands here.
final PrintLogCollector agentLogCollector = PrintLogCollector();

/// App-wide log. Prefix messages with `[Class.method]`.
///
/// Debug and profile builds print it with `debugPrint` (so Marionette
/// `get_logs` sees it in both); release builds print nothing.
/// Every build keeps the message (not the error) as a breadcrumb that crash
/// reports carry, so never put tokens or personal data in [message].
void appLog(String message, {Object? error, StackTrace? stackTrace}) {
  addBreadcrumb(message);
  if (kReleaseMode) return;
  debugPrint(error == null ? message : '$message: $error');
  if (stackTrace != null) debugPrint('$stackTrace');
}
