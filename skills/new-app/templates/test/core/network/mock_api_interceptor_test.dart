import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{PACKAGE}}/core/network/mock_api_interceptor.dart';

Dio _dioWith(Map<String, String> fixtures) =>
    Dio(BaseOptions(baseUrl: 'https://api.test'))..interceptors.add(
      MockApiInterceptor(
        load: (key) async =>
            fixtures[key] ?? (throw FlutterError('Unable to load asset: $key')),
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
