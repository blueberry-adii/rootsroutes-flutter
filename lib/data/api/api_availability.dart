import 'package:dio/dio.dart';

import '../../core/constants/app_config.dart';

enum ApiMode {
  /// We haven't tried to reach the backend yet.
  unknown,

  /// `/health` responded — HTTP services should be used.
  live,

  /// The backend is unreachable — HTTP services should fall back to mocks.
  offline,

  /// User (or config) explicitly forced mocks.
  forcedMock,
}

/// Small helper that probes the Node backend once and remembers the result.
class ApiAvailability {
  ApiMode _mode = ApiMode.unknown;
  DateTime? _lastCheck;
  String? _version;
  int? _uptimeSeconds;

  ApiMode get mode => _mode;
  bool get isLive => _mode == ApiMode.live;
  bool get isMock => _mode == ApiMode.offline || _mode == ApiMode.forcedMock;

  /// Backend semver reported by `/health` — null when we've never had a
  /// successful probe.
  String? get version => _version;
  int? get uptimeSeconds => _uptimeSeconds;

  /// Reachability check with a tight timeout so we don't stall the splash.
  Future<ApiMode> probe({Dio? dio}) async {
    if (AppConfig.forceMocks) {
      _mode = ApiMode.forcedMock;
      _lastCheck = DateTime.now();
      return _mode;
    }
    final client = dio ??
        Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 2),
          receiveTimeout: const Duration(seconds: 2),
        ));
    try {
      final r = await client.get(AppConfig.apiHealthUrl);
      if (r.statusCode == 200) {
        _mode = ApiMode.live;
        _parseHealthBody(r.data);
      } else {
        _mode = ApiMode.offline;
      }
    } catch (_) {
      _mode = ApiMode.offline;
    }
    _lastCheck = DateTime.now();
    return _mode;
  }

  /// Called by HTTP services when a request unexpectedly fails with a network
  /// error. Downgrades the app to mock mode so future calls short-circuit.
  void markOffline() {
    if (_mode == ApiMode.forcedMock) return;
    _mode = ApiMode.offline;
    _lastCheck = DateTime.now();
  }

  DateTime? get lastCheck => _lastCheck;

  /// Best-effort parse of `/health`'s `{ success, data: { version, uptime } }`.
  void _parseHealthBody(dynamic body) {
    if (body is! Map<String, dynamic>) return;
    // Newer envelope shape.
    final data = body['data'];
    final map = data is Map<String, dynamic> ? data : body;
    final v = map['version'];
    final u = map['uptimeSeconds'] ?? map['uptime'];
    _version = v is String ? v : null;
    _uptimeSeconds = u is num ? u.toInt() : null;
  }
}
