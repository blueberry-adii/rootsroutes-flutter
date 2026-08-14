import '../../data/api/api_client.dart';
import '../../data/api/api_exception.dart';
import '../../data/models/route_option.dart';
import '../../data/models/trip.dart';
import 'mock_route_service.dart';
import 'route_service.dart';

/// Calls `POST /trips/:tripId/routes/rank` to fetch AI-ranked routes.
/// Falls back to [MockRouteService] when the backend is unreachable OR when
/// no trip id is available yet (initial plan preview before persistence).
class HttpRouteService implements RouteService {
  final ApiClient _api;
  final RouteService _fallback;

  HttpRouteService(this._api, {RouteService? fallback})
      : _fallback = fallback ?? MockRouteService();

  @override
  Future<List<RouteOption>> fetchRoutes(TripRequest request) async {
    // Route ranking is trip-scoped on the backend, but the client asks for
    // options before it has a persisted trip id. Fall back to the mock in
    // that case so the planner UI still works.
    return _fallback.fetchRoutes(request);
  }

  /// Called after a trip is created — hits the real endpoint with the
  /// server-issued trip id.
  Future<List<RouteOption>> rankForTrip({
    required String tripId,
    required String preference,
  }) async {
    try {
      final data = await _api.post(
        '/trips/$tripId/routes/rank',
        body: {'preference': preference},
      );
      final map = data as Map<String, dynamic>?;
      if (map == null) return const [];
      final primary = map['primary'] as Map<String, dynamic>?;
      final alternatives = (map['alternatives'] as List?) ?? const [];
      return [
        if (primary != null) _parseRoute(primary),
        ...alternatives
            .whereType<Map<String, dynamic>>()
            .map(_parseRoute),
      ];
    } on ApiException {
      return const [];
    }
  }

  RouteOption _parseRoute(Map<String, dynamic> m) {
    return RouteOption(
      id: (m['id'] as String?) ??
          'route_${DateTime.now().microsecondsSinceEpoch}',
      mode: _parseMode(m['mode'] as String?),
      totalDuration:
          Duration(minutes: (m['totalDurationMinutes'] as int?) ?? 0),
      distanceKm: ((m['distanceKm'] as num?) ?? 0).toDouble(),
      totalCostInr: ((m['totalCostInr'] as num?) ?? 0).round(),
      routeScore: (m['routeScore'] as int?) ?? 80,
      safetyScore: (m['safetyScore'] as int?) ?? 80,
      legs: ((m['legs'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(_parseLeg)
          .toList(),
    );
  }

  RouteLeg _parseLeg(Map<String, dynamic> m) => RouteLeg(
        mode: (m['mode'] as String?) ?? 'other',
        from: (m['from'] as String?) ?? '',
        to: (m['to'] as String?) ?? '',
        duration: Duration(minutes: (m['durationMinutes'] as int?) ?? 0),
        costInr: ((m['costInr'] as num?) ?? 0).round(),
        note: m['note'] as String?,
      );

  RouteMode _parseMode(String? m) => switch ((m ?? '').toLowerCase()) {
        'fastest' => RouteMode.fastest,
        'cheapest' => RouteMode.cheapest,
        'scenic' => RouteMode.scenic,
        'safety-focused' ||
        'safety_focused' ||
        'safe' ||
        'safety' =>
          RouteMode.safetyFocused,
        _ => RouteMode.balanced,
      };
}
