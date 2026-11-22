import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{PACKAGE}}/core/debug/agent_log.dart';
import 'package:{{PACKAGE}}/core/debug/breadcrumbs.dart';
import 'package:{{PACKAGE}}/core/debug/error_reporter.dart';

void main() {
  group('breadcrumbs', () {
    setUp(clearBreadcrumbs);

    test('appLog keeps the message, not the error', () {
      appLog('[Test.run] start', error: StateError('secret detail'));

      expect(breadcrumbs, hasLength(1));
      expect(breadcrumbs.single, endsWith('[Test.run] start'));
    });

    test('keeps only the last 30 lines', () {
      for (var i = 0; i < 40; i++) {
        addBreadcrumb('line $i');
      }

      expect(breadcrumbs, hasLength(30));
      expect(breadcrumbs.first, endsWith('line 10'));
      expect(breadcrumbs.last, endsWith('line 39'));
    });
  });

  group('setCrashContext', () {
    test('keeps the latest value per key', () {
      setCrashContext('route', '/');
      setCrashContext('route', '/users/:id');

      expect(crashContext['route'], '/users/:id');
    });
  });

  group('isFatalFlutterError', () {
    test('build errors are fatal', () {
      final details = FlutterErrorDetails(
        exception: StateError('boom'),
        library: 'widgets library',
      );

      expect(isFatalFlutterError(details), isTrue);
    });

    test('image load and silent errors are not', () {
      final image = FlutterErrorDetails(
        exception: Exception('404'),
        library: 'image resource service',
      );
      final silent = FlutterErrorDetails(
        exception: Exception('quiet'),
        silent: true,
      );

      expect(isFatalFlutterError(image), isFalse);
      expect(isFatalFlutterError(silent), isFalse);
    });
  });
}
