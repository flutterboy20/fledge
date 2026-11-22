import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{PACKAGE}}/core/widgets/app_network_image.dart';
import 'package:{{PACKAGE}}/core/widgets/error_fallback.dart';

import '../../helpers/helpers.dart';

class _Throws extends StatelessWidget {
  const _Throws();

  @override
  Widget build(BuildContext context) => throw StateError('boom');
}

void main() {
  group('ErrorFallback', () {
    testWidgets('shows the localized message', (tester) async {
      await tester.pumpApp(const ErrorFallback());

      expect(find.textContaining('Something went wrong'), findsOneWidget);
    });

    testWidgets('works with no app above it', (tester) async {
      await tester.pumpWidget(const ErrorFallback());

      expect(find.text(ErrorFallback.fallbackMessage), findsOneWidget);
    });

    testWidgets('replaces a widget that throws in build', (tester) async {
      final original = ErrorWidget.builder;
      try {
        ErrorWidget.builder = errorFallbackBuilder;
        await tester.pumpApp(
          const Column(children: [_Throws(), Text('still here')]),
        );

        expect(tester.takeException(), isA<StateError>());
        expect(find.byType(ErrorFallback), findsOneWidget);
        expect(find.text('still here'), findsOneWidget);
      } finally {
        ErrorWidget.builder = original;
      }
    });
  });

  group('AppNetworkImage', () {
    testWidgets('shows a broken-image box when loading fails', (tester) async {
      // Widget tests answer every HTTP request with 400, so the load fails.
      await tester.pumpApp(
        const AppNetworkImage('https://example.com/a.png', width: 40),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();

      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
