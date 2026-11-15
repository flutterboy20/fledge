import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:{{PACKAGE}}/core/env/env.dart';
import 'package:{{PACKAGE}}/core/network/auth_interceptor.dart';
import 'package:{{PACKAGE}}/core/network/mock_api_interceptor.dart';

/// The only place the app creates its API [Dio]. Get it from get_it.
Dio createDio({required AuthInterceptor authInterceptor}) {
  return Dio(
    BaseOptions(
      // Looks redundant to the linter (the define is empty at analysis
      // time), but it is the real API URL at run time. Don't let
      // `dart fix` remove it.
      // ignore: avoid_redundant_argument_values
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  )..interceptors.addAll([
    authInterceptor,
    if (Env.isDevelopment) PrettyDioLogger(requestBody: true),
    // Last, so auth headers and logging still run on mocked requests.
    if (Env.isDevelopment && Env.useMockApi) MockApiInterceptor(),
  ]);
}
