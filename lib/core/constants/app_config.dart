/// Centralized runtime configuration.
///
/// Values default to sensible dev defaults and can be overridden at build
/// time via `--dart-define`, e.g.:
///
///   flutter run \
///     --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 \
///     --dart-define=MAPS_KEY=...
///
/// Never commit real secrets. See .env.example for the full list.
class AppConfig {
  AppConfig._();

  /// Base URL for the Node/Fastify backend monolith (see Backend.md).
  ///
  /// Defaults:
  ///  * Physical iOS/desktop: http://localhost:8000/api/v1
  ///  * Android emulator: pass --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );

  /// Health-check endpoint. If this responds, we assume the backend is up.
  static String get apiHealthUrl {
    final uri = Uri.parse(apiBaseUrl);
    // Strip the /api/v1 suffix — health lives at the app root.
    return uri.replace(path: '/health').toString();
  }

  /// Future Python AI microservice sitting behind the Node backend.
  /// Not called directly by the app — routed through the Node backend.
  static const String aiBaseUrl = String.fromEnvironment(
    'AI_BASE_URL',
    defaultValue: '',
  );

  static const String routingBaseUrl = String.fromEnvironment(
    'ROUTING_BASE_URL',
    defaultValue: '',
  );

  static const String mapsKey = String.fromEnvironment(
    'MAPS_KEY',
    defaultValue: 'REPLACE_WITH_MAPS_KEY',
  );

  /// If true, skip the /health probe entirely and always use in-memory mocks.
  /// Useful for offline demo or when you don't want the startup latency of a
  /// TCP timeout when the backend is known to be down.
  static const bool forceMocks = bool.fromEnvironment(
    'FORCE_MOCKS',
    defaultValue: false,
  );
}
