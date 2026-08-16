import '../../data/api/api_client.dart';
import '../../data/models/route_option.dart';

/// Backend-only route service. Only trip-scoped route ranking is supported
/// — pre-trip route options require a trip id which the backend expects.
/// Callers must handle exceptions and render a retry state.
class HttpRouteService {
  final ApiClient _api;

  const HttpRouteService(this._api);

  /// Called after a trip is created — hits POST /trips/:id/routes/rank
  /// with the server-issued trip id. Throws on network / server failure.
  Future<List<RouteOption>> rankForTrip({
    required String tripId,
    required String preference,
  }) async {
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
      ...alternatives.whereType<Map<String, dynamic>>().map(_parseRoute),
    ];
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
