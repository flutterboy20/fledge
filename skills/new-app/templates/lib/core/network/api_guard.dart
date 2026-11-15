import 'package:dio/dio.dart';
import 'package:{{PACKAGE}}/core/result/result.dart';

/// Runs [call] and converts any error into a [Failure].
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
  } on DioException catch (e) {
    return Failure(mapDioException(e));
  } on Object catch (e) {
    return Failure(UnknownFailure(e.toString()));
  }
}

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
