import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{PACKAGE}}/core/network/mock_api_interceptor.dart';

Dio _dioWith(Map<String, String> fixtures, {String scenario = ''}) =>
    Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..interceptors.add(
        MockApiInterceptor(
          load: (key) async =>
              fixtures[key] ??
              (throw FlutterError('Unable to load asset: $key')),
          scenario: scenario,
        ),
      );

void main() {
  group('MockApiInterceptor', () {
    test('maps method and path to a fixture name', () {
      expect(
        MockApiInterceptor.fixtureName(
          RequestOptions(path: '/users/42?page=1', method: 'GET'),
        ),
        'get_users_42',
      );
    });

    test('maps id segments to id when asked', () {
      expect(
        MockApiInterceptor.fixtureName(
          RequestOptions(path: '/orders/42/items/7', method: 'GET'),
          ids: true,
        ),
        'get_orders_id_items_id',
      );
      expect(
        MockApiInterceptor.fixtureName(
          RequestOptions(
            path: '/users/3f2b8c1e-9a4d-4e5f-8b6a-1c2d3e4f5a6b',
            method: 'GET',
          ),
          ids: true,
        ),
        'get_users_id',
      );
      expect(
        MockApiInterceptor.fixtureName(
          RequestOptions(path: '/orders/v2', method: 'GET'),
          ids: true,
        ),
        'get_orders_v2',
      );
    });

    test('an id without its own fixture uses the id fixture', () async {
      final dio = _dioWith({
        'assets/mock_api/get_orders_id.json':
            '{"status": 200, "delay_ms": 0, "body": {"title": "any"}}',
      });

      final response = await dio.get<Map<String, dynamic>>('/orders/2');

      expect(response.data, {'title': 'any'});
    });

    test('an exact id fixture wins over the id fixture', () async {
      final dio = _dioWith({
        'assets/mock_api/get_orders_id.json':
            '{"status": 200, "delay_ms": 0, "body": {"title": "any"}}',
        'assets/mock_api/get_orders_42.json':
            '{"status": 200, "delay_ms": 0, "body": {"title": "42"}}',
      });

      final response = await dio.get<Map<String, dynamic>>('/orders/42');

      expect(response.data, {'title': '42'});
    });

    test('a scenario id fixture wins over the default exact one', () async {
      final dio = _dioWith({
        'assets/mock_api/get_orders_42.json':
            '{"status": 200, "delay_ms": 0, "body": {"title": "default"}}',
        'assets/mock_api/big.get_orders_id.json':
            '{"status": 200, "delay_ms": 0, "body": {"title": "big"}}',
      }, scenario: 'big');

      final response = await dio.get<Map<String, dynamic>>('/orders/42');

      expect(response.data, {'title': 'big'});
    });

    test('answers with the fixture body', () async {
      final dio = _dioWith({
        'assets/mock_api/get_me.json':
            '{"status": 200, "delay_ms": 0, "body": {"name": "Ada"}}',
      });

      final response = await dio.get<Map<String, dynamic>>('/me');

      expect(response.data, {'name': 'Ada'});
    });

    test('rejects with the fixture status', () async {
      final dio = _dioWith({
        'assets/mock_api/post_auth_login.json':
            '{"status": 422, "delay_ms": 0, "body": {"message": "bad"}}',
      });

      await expectLater(
        dio.post<dynamic>('/auth/login'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            422,
          ),
        ),
      );
    });

    test('a scenario reads its own fixture first', () async {
      final dio = _dioWith({
        'assets/mock_api/get_orders.json':
            '{"status": 200, "delay_ms": 0, "body": []}',
        'assets/mock_api/orders_many.get_orders.json':
            '{"status": 200, "delay_ms": 0, "body": [1, 2, 3]}',
      }, scenario: 'orders_many');

      final response = await dio.get<List<dynamic>>('/orders');

      expect(response.data, [1, 2, 3]);
    });

    test('a scenario without its own fixture uses the default', () async {
      final dio = _dioWith({
        'assets/mock_api/get_me.json':
            '{"status": 200, "delay_ms": 0, "body": {"name": "Ada"}}',
      }, scenario: 'orders_many');

      final response = await dio.get<Map<String, dynamic>>('/me');

      expect(response.data, {'name': 'Ada'});
    });

    test('rejects a fixture that is not a JSON object', () async {
      final dio = _dioWith({'assets/mock_api/get_me.json': '[1, 2]'});

      await expectLater(
        dio.get<dynamic>('/me'),
        throwsA(
          isA<DioException>().having((e) => e.response, 'response', isNull),
        ),
      );
    });

    test('rejects with 404 when no fixture exists', () async {
      await expectLater(
        _dioWith({}).get<dynamic>('/missing'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            404,
          ),
        ),
      );
    });
  });
}
