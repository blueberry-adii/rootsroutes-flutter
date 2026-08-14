import 'package:dio/dio.dart';

import '../../core/constants/app_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

/// Thin wrapper over Dio that:
///  * points at [AppConfig.apiBaseUrl]
///  * attaches `Authorization: Bearer <token>` when a token is stored
///  * unwraps the `{ success, data }` envelope
///  * normalises errors into [ApiException]
///  * attempts a single silent token refresh on 401
class ApiClient {
  final Dio _dio;
  final TokenStorage tokens;

  ApiClient({Dio? dio, TokenStorage? tokens})
      : _dio = dio ?? _defaultDio(),
        tokens = tokens ?? TokenStorage() {
    _dio.interceptors.add(_AuthInterceptor(this.tokens));
    _dio.interceptors.add(_RefreshInterceptor(_dio, this.tokens));
  }

  static Dio _defaultDio() => Dio(
        BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: const Duration(seconds: 8),
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'Content-Type': 'application/json'},
        ),
      );

  /// GET a `{ success, data: T }` envelope and return the `data` payload.
  Future<dynamic> getData(String path, {Map<String, dynamic>? query}) async {
    return _run(() => _dio.get(path, queryParameters: query));
  }

  /// GET a `{ success, data: [...], pagination }` envelope.
  Future<({List<dynamic> data, Map<String, dynamic>? pagination})> getList(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final resp = await _dio.get(path, queryParameters: query);
      final body = _requireEnvelope(resp);
      final list = (body['data'] as List?) ?? const [];
      final pagination = body['pagination'] as Map<String, dynamic>?;
      return (data: list, pagination: pagination);
    } on DioException catch (e) {
      throw _fromDio(e);
    }
  }

  Future<dynamic> post(String path, {Object? body}) =>
      _run(() => _dio.post(path, data: body));

  Future<dynamic> patch(String path, {Object? body}) =>
      _run(() => _dio.patch(path, data: body));

  Future<dynamic> put(String path, {Object? body}) =>
      _run(() => _dio.put(path, data: body));

  Future<dynamic> delete(String path) => _run(() => _dio.delete(path));

  Future<dynamic> _run(Future<Response> Function() call) async {
    try {
      final resp = await call();
      final env = _requireEnvelope(resp);
      return env['data'];
    } on DioException catch (e) {
      throw _fromDio(e);
    }
  }

  Map<String, dynamic> _requireEnvelope(Response r) {
    final body = r.data;
    if (body is! Map<String, dynamic>) {
      throw ApiException(
        code: 'MALFORMED_RESPONSE',
        message: 'Backend returned a non-JSON body.',
        statusCode: r.statusCode,
      );
    }
    if (body['success'] != true) {
      final err = (body['error'] as Map<String, dynamic>?) ?? const {};
      throw ApiException(
        code: (err['code'] as String?) ?? 'UNKNOWN',
        message: (err['message'] as String?) ?? 'Request failed.',
        statusCode: r.statusCode,
      );
    }
    return body;
  }

  ApiException _fromDio(DioException e) {
    // Backend returned an error envelope with a non-2xx status code.
    if (e.response?.data is Map<String, dynamic>) {
      final body = e.response!.data as Map<String, dynamic>;
      final err = (body['error'] as Map<String, dynamic>?) ?? const {};
      return ApiException(
        code: (err['code'] as String?) ?? 'HTTP_${e.response?.statusCode}',
        message: (err['message'] as String?) ?? e.message ?? 'Request failed.',
        statusCode: e.response?.statusCode,
        cause: e,
      );
    }
    // No response at all — timeout / connection refused / DNS / etc.
    return ApiException(
      code: e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.receiveTimeout ||
              e.type == DioExceptionType.sendTimeout
          ? 'TIMEOUT'
          : 'NETWORK_ERROR',
      message: e.message ?? 'Could not reach the server.',
      cause: e,
    );
  }
}

class _AuthInterceptor extends Interceptor {
  final TokenStorage _tokens;
  _AuthInterceptor(this._tokens);

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final tok = await _tokens.accessToken();
    if (tok != null && tok.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $tok';
    }
    handler.next(options);
  }
}

/// If a request comes back 401, try one token refresh and retry once.
class _RefreshInterceptor extends Interceptor {
  final Dio _dio;
  final TokenStorage _tokens;
  bool _refreshing = false;

  _RefreshInterceptor(this._dio, this._tokens);

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode != 401 || _refreshing) {
      return handler.next(err);
    }
    // Prevent infinite loop on the refresh endpoint itself.
    if ((err.requestOptions.path).contains('/auth/refresh')) {
      await _tokens.clear();
      return handler.next(err);
    }
    final refresh = await _tokens.refreshToken();
    if (refresh == null || refresh.isEmpty) return handler.next(err);
    _refreshing = true;
    try {
      final r = await _dio.post('/auth/refresh',
          data: {'refreshToken': refresh},
          options: Options(headers: {'Authorization': null}));
      final body = r.data;
      final data =
          body is Map<String, dynamic> ? body['data'] as Map<String, dynamic>? : null;
      final newAccess = data?['accessToken'] as String?;
      if (newAccess == null) {
        await _tokens.clear();
        return handler.next(err);
      }
      await _tokens.saveAccess(newAccess);
      // Retry original request with new token.
      final opts = err.requestOptions;
      opts.headers['Authorization'] = 'Bearer $newAccess';
      final retried = await _dio.fetch(opts);
      return handler.resolve(retried);
    } on DioException {
      await _tokens.clear();
      return handler.next(err);
    } finally {
      _refreshing = false;
    }
  }
}
