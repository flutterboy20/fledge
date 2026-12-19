import 'package:flutter_test/flutter_test.dart';
import 'package:{{PACKAGE}}/core/router/start_location.dart';

void main() {
  group('startLocation', () {
    test('opens START_ROUTE in debug builds', () {
      expect(startLocation('/orders/42', debug: true, home: '/'), '/orders/42');
    });

    test('ignores START_ROUTE in release builds', () {
      expect(startLocation('/orders/42', debug: false, home: '/'), '/');
    });

    test('opens home when START_ROUTE is empty or not a path', () {
      expect(startLocation('', debug: true, home: '/'), '/');
      expect(startLocation('orders', debug: true, home: '/'), '/');
    });
  });
}
