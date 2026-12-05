import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:{{PACKAGE}}/core/debug/agent_log.dart';
import 'package:{{PACKAGE}}/core/debug/error_reporter.dart';
import 'package:{{PACKAGE}}/core/di/injection.dart';
import 'package:{{PACKAGE}}/core/env/env.dart';
import 'package:{{PACKAGE}}/core/widgets/error_fallback.dart';

class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    appLog('onChange(${bloc.runtimeType}, $change)');
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    reportError(error, stackTrace, reason: '[${bloc.runtimeType}] onError');
    super.onError(bloc, error, stackTrace);
  }
}

/// Everything runs in one zone, so the binding and `runApp` share it and
/// `print` output reaches the agent log.
Future<void> bootstrap(FutureOr<Widget> Function() builder) {
  return runZoned(
    () async {
      // Marionette lets AI agents see and drive the app. Debug and profile
      // builds only: kReleaseMode is a compile-time constant, so release
      // builds drop this branch and never start it.
      if (!kReleaseMode) {
        MarionetteBinding.ensureInitialized(
          MarionetteConfiguration(logCollector: agentLogCollector),
        );
      } else {
        WidgetsFlutterBinding.ensureInitialized();
      }

      // Uncaught errors: framework (build, layout, paint) and async/platform.
      FlutterError.onError = (details) {
        reportError(
          details.exception,
          details.stack ?? StackTrace.current,
          reason: '[FlutterError] ${details.context ?? 'framework error'}',
          fatal: isFatalFlutterError(details),
        );
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        reportError(error, stack, reason: 'Uncaught async error', fatal: true);
        return true;
      };
      // A widget that throws in build shows a small notice instead of a grey
      // box. Debug builds keep the red error screen.
      if (!kDebugMode) ErrorWidget.builder = errorFallbackBuilder;
      setCrashContext('flavor', Env.flavor.name);

      Bloc.observer = const AppBlocObserver();

      configureDependencies();

      final app = await builder();
      // MarionetteDeviceConfig lets agents switch text scale and dark mode.
      runApp(!kReleaseMode ? MarionetteDeviceConfig(child: app) : app);
    },
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) {
        parent.print(zone, line);
        if (!kReleaseMode) agentLogCollector.addLog(line);
      },
    ),
  );
}
