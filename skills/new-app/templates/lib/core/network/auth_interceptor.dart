import 'package:dio/dio.dart';
import 'package:{{PACKAGE}}/core/storage/token_storage.dart';

/// Exchanges a refresh token for new tokens. Return null when the session
/// can't be refreshed (the user must log in again).
typedef TokenRefresher = Future<AuthTokens?> Function(String refreshToken);

/// Adds the bearer token and refreshes it once on 401.
///
/// It is a [QueuedInterceptor]: requests that fail together wait in line,
/// so parallel 401s trigger a single refresh.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({required TokenStorage storage, Dio? retryDio})
    : _storage = storage,
      _retryDio = retryDio ?? Dio();

  final TokenStorage _storage;
  final Dio _retryDio;

  /// Set by the auth feature once it exists.
  TokenRefresher? refresher;

  /// Called when refresh fails, e.g. to send the user back to login.
  void Function()? onSessionExpired;

  static const _retriedKey = 'auth_retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.readAccessToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final refresher = this.refresher;
    if (err.response?.statusCode != 401 ||
        refresher == null ||
        options.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    // Another queued request may already have refreshed the token.
    final current = await _storage.readAccessToken();
    final used = (options.headers['Authorization'] as String?)?.substring(7);
    if (current != null && current != used) {
      await _retry(options, current, handler);
      return;
    }

    final refreshToken = await _storage.readRefreshToken();
    final tokens = refreshToken == null ? null : await refresher(refreshToken);
    if (tokens == null) {
      await _storage.clear();
      onSessionExpired?.call();
      handler.next(err);
      return;
    }

    await _storage.save(tokens);
    await _retry(options, tokens.accessToken, handler);
  }

  Future<void> _retry(
    RequestOptions options,
    String accessToken,
    ErrorInterceptorHandler handler,
  ) async {
    options
      ..headers['Authorization'] = 'Bearer $accessToken'
      ..extra[_retriedKey] = true;
    try {
      handler.resolve(await _retryDio.fetch<dynamic>(options));
      // fledge:allow - passed on to guard(), which logs and reports it.
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
