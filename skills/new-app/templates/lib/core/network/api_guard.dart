import 'package:dio/dio.dart';
import 'package:{{PACKAGE}}/core/debug/agent_log.dart';
import 'package:{{PACKAGE}}/core/debug/error_reporter.dart';
import 'package:{{PACKAGE}}/core/result/result.dart';

/// Runs [call] and converts any error into a [Failure].
///
/// Expected failures (no network, timeout, 401, 4xx) are logged. Unexpected
/// ones (5xx, parse errors, anything else) are also sent to the crash tool.
///
/// ```dart
/// Future<Result<User>> me() => guard(() async {
///   final res = await _dio.get<Map<String, dynamic>>('/me');
///   return User.fromJson(res.data!);
/// });
/// ```
Future<Result<T>> guard<T>(Future<T> Function() call) async {
  try {
    return Success(await call());
  } on DioException catch (e, s) {
    final failure = mapDioException(e);
    final reason =
        '[guard] ${e.requestOptions.method} ${e.requestOptions.path} '
        '-> ${failure.runtimeType}';
    if (_isUnexpected(failure)) {
      reportError(e, s, reason: reason);
    } else {
      appLog(reason);
    }
    return Failure(failure);
  } on Object catch (e, s) {
    reportError(e, s, reason: '[guard] unexpected error');
    return Failure(UnknownFailure(e.toString()));
  }
}

bool _isUnexpected(AppFailure failure) => switch (failure) {
  ServerFailure(:final statusCode) => statusCode == null || statusCode >= 500,
  UnknownFailure() => true,
  _ => false,
};

AppFailure mapDioException(DioException e) => switch (e.type) {
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout => const TimeoutFailure(),
  DioExceptionType.connectionError => const NetworkFailure(),
  DioExceptionType.badResponse when e.response?.statusCode == 401 =>
    const UnauthorizedFailure(),
  DioExceptionType.badResponse => ServerFailure(
    _serverMessage(e.response),
    statusCode: e.response?.statusCode,
  ),
  _ => UnknownFailure(e.message ?? 'Something went wrong'),
};

/// Reads `{"message": "..."}` from the error body. Adjust to your API.
String _serverMessage(Response<dynamic>? response) {
  final data = response?.data;
  return switch (data) {
    {'message': final String message} => message,
    _ => 'Server error (${response?.statusCode})',
  };
}
