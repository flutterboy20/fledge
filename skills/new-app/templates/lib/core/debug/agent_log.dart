import 'package:flutter/foundation.dart';
import 'package:marionette_flutter/marionette_flutter.dart';

/// Debug-only sink that lets AI agents read app logs through Marionette
/// (`get_logs`). Wired up in `bootstrap.dart`: every `print` in the app zone,
/// including `debugPrint`, lands here.
final PrintLogCollector agentLogCollector = PrintLogCollector();

/// App-wide debug log. Uses `debugPrint`, in debug builds only: release
/// builds print nothing. Prefix messages with `[Class.method]`.
void appLog(String message, {Object? error, StackTrace? stackTrace}) {
  if (!kDebugMode) return;
  debugPrint(error == null ? message : '$message: $error');
  if (stackTrace != null) debugPrint('$stackTrace');
}
