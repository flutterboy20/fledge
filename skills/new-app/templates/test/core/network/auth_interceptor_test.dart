import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:{{PACKAGE}}/core/network/auth_interceptor.dart';
import 'package:{{PACKAGE}}/core/storage/token_storage.dart';

class _MockTokenStorage extends Mock implements TokenStorage {}

/// Answers 200 only for `Bearer valid`, 401 for anything else.
class _FakeApi implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final ok = options.headers['Authorization'] == 'Bearer valid';
    return ResponseBody.fromString(
      ok ? '{"ok":true}' : '{"message":"unauthorized"}',
      ok ? 200 : 401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _MockTokenStorage storage;
  late _FakeApi api;
  late AuthInterceptor interceptor;
  late Dio dio;
  var refreshCalls = 0;

  setUpAll(() {
    registerFallbackValue(
      const AuthTokens(accessToken: '', refreshToken: ''),
    );
  });

  setUp(() {
    storage = _MockTokenStorage();
    api = _FakeApi();
    refreshCalls = 0;
    when(() => storage.readRefreshToken()).thenAnswer((_) async => 'refresh');
    when(() => storage.save(any())).thenAnswer((_) async {});
    when(() => storage.clear()).thenAnswer((_) async {});

    interceptor = AuthInterceptor(
      storage: storage,
      retryDio: Dio()..httpClientAdapter = api,
    );
    dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = api
      ..interceptors.add(interceptor);
  });

  test('adds the stored access token as a bearer header', () async {
    when(() => storage.readAccessToken()).thenAnswer((_) async => 'valid');

    final response = await dio.get<dynamic>('/me');

    expect(response.statusCode, 200);
    expect(api.requests.single.headers['Authorization'], 'Bearer valid');
  });

  test('refreshes once on 401 and retries with the new token', () async {
    var token = 'expired';
    when(() => storage.readAccessToken()).thenAnswer((_) async => token);
    when(() => storage.save(any())).thenAnswer((inv) async {
      token = (inv.positionalArguments.single as AuthTokens).accessToken;
    });
    interceptor.refresher = (_) async {
      refreshCalls++;
      return const AuthTokens(accessToken: 'valid', refreshToken: 'r2');
    };

    final response = await dio.get<dynamic>('/me');

    expect(response.statusCode, 200);
    expect(refreshCalls, 1);
    expect(api.requests.last.headers['Authorization'], 'Bearer valid');
  });

  test('clears tokens and reports expiry when refresh fails', () async {
    when(() => storage.readAccessToken()).thenAnswer((_) async => 'expired');
    var expired = false;
    interceptor
      ..refresher = ((_) async => null)
      ..onSessionExpired = () => expired = true;

    await expectLater(
      dio.get<dynamic>('/me'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          401,
        ),
      ),
    );
    expect(expired, isTrue);
    verify(() => storage.clear()).called(1);
  });

  test('passes 401 through untouched when no refresher is set', () async {
    when(() => storage.readAccessToken()).thenAnswer((_) async => 'expired');

    await expectLater(dio.get<dynamic>('/me'), throwsA(isA<DioException>()));
    expect(api.requests, hasLength(1));
  });
}
