/// Typed exception raised whenever the Node backend returns an error envelope
/// or a network/timeout failure occurs.
class ApiException implements Exception {
  final String code;
  final String message;
  final int? statusCode;
  final Object? cause;

  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.cause,
  });

  /// The client couldn't reach the backend at all (DNS, refused, timeout).
  bool get isNetworkFailure =>
      code == 'NETWORK_ERROR' || code == 'TIMEOUT' || statusCode == null;

  bool get isAuthFailure => statusCode == 401 || code == 'UNAUTHORIZED';

  @override
  String toString() => 'ApiException($code · $statusCode): $message';
}
