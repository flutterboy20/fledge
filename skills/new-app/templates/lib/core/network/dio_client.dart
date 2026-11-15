import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:{{PACKAGE}}/core/env/env.dart';
import 'package:{{PACKAGE}}/core/network/auth_interceptor.dart';

/// The only place the app creates its API [Dio]. Get it from get_it.
Dio createDio({required AuthInterceptor authInterceptor}) {
  return Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  )..interceptors.addAll([
    authInterceptor,
    if (Env.isDevelopment) PrettyDioLogger(requestBody: true),
  ]);
}
