import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{PACKAGE}}/core/network/api_guard.dart';
import 'package:{{PACKAGE}}/core/result/result.dart';

DioException _error(DioExceptionType type, {int? status, Object? data}) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response<dynamic>(
            requestOptions: options,
            statusCode: status,
            data: data,
          ),
  );
}

Future<AppFailure> _failureOf(Exception error) async {
  final result = await guard<int>(() async => throw error);
  return (result as Failure<int>).failure;
}

void main() {
  group('guard', () {
    test('returns Success with the value when the call succeeds', () async {
      final result = await guard(() async => 42);

      expect(result, isA<Success<int>>().having((s) => s.value, 'value', 42));
    });

    test('maps timeouts to TimeoutFailure', () async {
      final failure = await _failureOf(
        _error(DioExceptionType.receiveTimeout),
      );

      expect(failure, const TimeoutFailure());
    });

    test('maps connection errors to NetworkFailure', () async {
      final failure = await _failureOf(
        _error(DioExceptionType.connectionError),
      );

      expect(failure, const NetworkFailure());
    });

    test('maps 401 to UnauthorizedFailure', () async {
      final failure = await _failureOf(
        _error(DioExceptionType.badResponse, status: 401),
      );

      expect(failure, const UnauthorizedFailure());
    });

    test('maps other bad responses to ServerFailure with the API message',
        () async {
      final failure = await _failureOf(
        _error(
          DioExceptionType.badResponse,
          status: 500,
          data: {'message': 'boom'},
        ),
      );

      expect(
        failure,
        isA<ServerFailure>()
            .having((f) => f.message, 'message', 'boom')
            .having((f) => f.statusCode, 'statusCode', 500),
      );
    });

    test('maps any other error to UnknownFailure', () async {
      final failure = await _failureOf(const FormatException('bad json'));

      expect(failure, isA<UnknownFailure>());
    });
  });
}
