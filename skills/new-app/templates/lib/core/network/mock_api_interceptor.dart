import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:{{PACKAGE}}/core/debug/agent_log.dart';
import 'package:{{PACKAGE}}/core/env/env.dart';

/// Development flavor only (`"USE_MOCK_API": true` in env/development.json,
/// or `--dart-define=USE_MOCK_API=true` for one launch):
/// answers API requests from JSON fixtures, so screens can be built and
/// checked before the real endpoint exists.
///
/// `POST /auth/login` reads `assets/mock_api/post_auth_login.json`:
/// ```json
/// {"status": 200, "delay_ms": 300, "body": {"accessToken": "..."}}
/// ```
/// With a scenario (`--dart-define=MOCK_SCENARIO=orders_many`), it reads
/// `assets/mock_api/orders_many.post_auth_login.json` first and falls back to
/// the default fixture, so one run can show one known set of data. Scenario
/// files sit in the same folder: Flutter asset folders aren't recursive.
/// Ids: `GET /orders/42` without `get_orders_42.json` reads `get_orders_id.json`,
/// so one fixture serves every id (number or UUID segments). Its body is the
/// same for every id. Order: scenario exact, scenario id, exact, id.
/// A missing fixture answers 404.
class MockApiInterceptor extends Interceptor {
  MockApiInterceptor({
    Future<String> Function(String key)? load,
    String scenario = Env.mockScenario,
  }) : _load = load ?? rootBundle.loadString,
       _scenario = scenario;

  final Future<String> Function(String key) _load;
  final String _scenario;

  /// `GET /users/42?x=1` -> `get_users_42`; with [ids], `get_users_id`.
  static String fixtureName(RequestOptions options, {bool ids = false}) {
    final segments = options.path
        .split('?')
        .first
        .split('/')
        .where((s) => s.isNotEmpty)
        .map((s) => ids && _id.hasMatch(s) ? 'id' : s);
    final path = segments.isEmpty ? 'root' : segments.join('_');
    return '${options.method.toLowerCase()}_$path';
  }

  /// A number or a UUID.
  static final _id = RegExp(
    r'^(\d+|[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})$',
  );

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final names = {fixtureName(options), fixtureName(options, ids: true)};
    final defaultKey = 'assets/mock_api/${names.first}.json';
    final keys = [
      if (_scenario.isNotEmpty)
        for (final n in names) 'assets/mock_api/$_scenario.$n.json',
      for (final n in names) 'assets/mock_api/$n.json',
    ];
    String? key;
    String? text;
    for (final k in keys) {
      try {
        text = await _load(k);
        key = k;
        break;
      } on Object {
        // Try the next one: a scenario or id file is optional.
      }
    }
    if (text == null) {
      appLog('[MockApi] no fixture, tried ${keys.join(', ')}');
      handler.reject(
        DioException.badResponse(
          statusCode: 404,
          requestOptions: options,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: 404,
            data: {'message': 'No mock fixture: $defaultKey'},
          ),
        ),
      );
      return;
    }

    final Map<String, dynamic> fixture;
    try {
      fixture = jsonDecode(text) as Map<String, dynamic>;
    } on Object catch (e, s) {
      appLog('[MockApi] bad JSON in $key', error: e, stackTrace: s);
      handler.reject(DioException(requestOptions: options, error: e));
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
