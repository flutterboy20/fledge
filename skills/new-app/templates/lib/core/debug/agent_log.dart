import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:marionette_flutter/marionette_flutter.dart';

/// Debug-only sink that lets AI agents read app logs through Marionette
/// (`get_logs`). Wired up in `bootstrap.dart`.
final PrintLogCollector agentLogCollector = PrintLogCollector();

/// App-wide log call: DevTools/console always, Marionette in debug builds.
void appLog(String message, {Object? error, StackTrace? stackTrace}) {
  developer.log(message, error: error, stackTrace: stackTrace);
  if (kDebugMode) {
    agentLogCollector.addLog(error == null ? message : '$message: $error');
  }
}
