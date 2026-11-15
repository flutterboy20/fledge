import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:{{PACKAGE}}/core/debug/agent_log.dart';

/// Development flavor only (`"USE_MOCK_API": true` in env/development.json):
/// answers API requests from JSON fixtures, so screens can be built and
/// checked before the real endpoint exists.
///
/// `POST /auth/login` reads `assets/mock_api/post_auth_login.json`:
/// ```json
/// {"status": 200, "delay_ms": 300, "body": {"accessToken": "..."}}
/// ```
/// A missing fixture answers 404.
class MockApiInterceptor extends Interceptor {
  MockApiInterceptor({Future<String> Function(String key)? load})
    : _load = load ?? rootBundle.loadString;

  final Future<String> Function(String key) _load;

  /// `GET /users/42?x=1` -> `get_users_42`.
  static String fixtureName(RequestOptions options) {
    final segments = options.path
        .split('?')
        .first
        .split('/')
        .where((s) => s.isNotEmpty);
    final path = segments.isEmpty ? 'root' : segments.join('_');
    return '${options.method.toLowerCase()}_$path';
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final key = 'assets/mock_api/${fixtureName(options)}.json';
    final Map<String, dynamic> fixture;
    try {
      fixture = jsonDecode(await _load(key)) as Map<String, dynamic>;
    } on FormatException catch (e, s) {
      appLog('[MockApi] bad JSON in $key', error: e, stackTrace: s);
      handler.reject(DioException(requestOptions: options, error: e));
      return;
    } on Object catch (e, s) {
      appLog('[MockApi] no fixture $key', error: e, stackTrace: s);
      handler.reject(
        DioException.badResponse(
          statusCode: 404,
          requestOptions: options,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: 404,
            data: {'message': 'No mock fixture: $key'},
          ),
        ),
      );
      return;
    }

    final status = fixture['status'] as int? ?? 200;
    await Future<void>.delayed(
      Duration(milliseconds: fixture['delay_ms'] as int? ?? 300),
    );
    final response = Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: fixture['body'],
    );
    appLog('[MockApi] ${options.method} ${options.path} -> $status');
    if (status >= 200 && status < 300) {
      handler.resolve(response);
    } else {
      handler.reject(
        DioException.badResponse(
          statusCode: status,
          requestOptions: options,
          response: response,
        ),
      );
    }
  }
}
