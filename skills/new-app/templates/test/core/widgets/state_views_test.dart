import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{PACKAGE}}/core/result/app_failure.dart';
import 'package:{{PACKAGE}}/core/widgets/empty_view.dart';
import 'package:{{PACKAGE}}/core/widgets/error_view.dart';

import '../../helpers/helpers.dart';

void main() {
  group('ErrorView', () {
    testWidgets('shows the failure message and calls onRetry', (tester) async {
      var retries = 0;
      await tester.pumpApp(
        ErrorView(failure: const NetworkFailure(), onRetry: () => retries++),
      );

      expect(find.textContaining('internet'), findsOneWidget);
      await tester.tap(find.byKey(const Key('error_retry')));
      expect(retries, 1);
    });

    testWidgets('has no retry button without onRetry', (tester) async {
      await tester.pumpApp(const ErrorView(failure: UnknownFailure()));

      expect(find.byKey(const Key('error_retry')), findsNothing);
    });
  });

  group('EmptyView', () {
    testWidgets('shows the default message', (tester) async {
      await tester.pumpApp(const EmptyView());

      expect(find.text('Nothing here yet'), findsOneWidget);
    });
  });
}
