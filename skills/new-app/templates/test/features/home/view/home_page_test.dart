import 'package:flutter_test/flutter_test.dart';
import 'package:{{PACKAGE}}/features/home/view/home_page.dart';

import '../../../helpers/helpers.dart';

void main() {
  group('HomePage', () {
    testWidgets('shows the title and welcome text', (tester) async {
      await tester.pumpApp(const HomePage());

      expect(find.text('Home'), findsOneWidget);
      expect(find.textContaining('Welcome'), findsOneWidget);
    });
  });
}
