import '../../data/api/api_client.dart';
import '../../data/api/api_dtos.dart';
import '../../data/api/api_exception.dart';
import '../../data/models/itinerary.dart';
import '../../data/models/trip.dart';
import 'ai_trip_planner_service.dart';
import 'mock_ai_trip_planner_service.dart';

/// Calls the Node backend's AI proxy (`POST /ai/generate-itinerary`), which
/// forwards to the Python service. If anything about the response is
/// unrecognised, we fall back to [MockAiTripPlannerService] so the demo
/// never breaks. The client parses defensively — the AI team can enrich the
/// response over time without redeploying Flutter.
class HttpAiTripPlannerService implements AiTripPlannerService {
  final ApiClient _api;
  final AiTripPlannerService _fallback;

  HttpAiTripPlannerService(this._api,
      {AiTripPlannerService? fallback})
      : _fallback = fallback ?? MockAiTripPlannerService();

  @override
  Future<GeneratedItinerary> generate(TripRequest request) async {
    try {
      final data = await _api.post(
        '/ai/generate-itinerary',
        body: request.toApiPayload(),
      );
      final map = data as Map<String, dynamic>?;
      if (map == null) return _fallback.generate(request);
      return _parse(map, request);
    } on ApiException {
      return _fallback.generate(request);
    } catch (_) {
      return _fallback.generate(request);
    }
  }

  /// Best-effort parser. Any missing top-level field triggers a fallback so
  /// the UI always gets a fully-formed itinerary.
  Future<GeneratedItinerary> _parse(
      Map<String, dynamic> map, TripRequest request) async {
    // Ask the mock planner for a baseline body first — we merge server values
    // on top of it. This means partial backend responses still produce a
    // usable itinerary today, and richer responses transparently take over
    // as the Python service matures.
    final base = await _fallback.generate(request);

    T pick<T>(String key, T fallback) {
      final v = map[key];
      if (v == null) return fallback;
      if (v is T) return v;
      if (T == double && v is num) return v.toDouble() as T;
      if (T == int && v is num) return v.toInt() as T;
      return fallback;
    }

    final id = (map['id'] as String?) ?? base.id;
    final estimated =
        pick<int>('estimatedBudgetInr', base.estimatedBudgetInr);
    final routeScore = pick<int>('routeScore', base.routeScore);
    final rootsScore = pick<int>('rootsScore', base.rootsScore);
    final safety = _parseSafetyIndicator(
        map['safetyIndicator'] as String?, base.safetyIndicator);

    final explanations = ((map['explanations'] as List?) ?? const [])
        .whereType<String>()
        .toList();

    // Optional: server-generated itinerary days. If provided, hydrate them
    // through the DTO parser. Otherwise keep the mock-generated days.
    final serverDays = (map['tripDays'] as List?) ?? const [];
    final days = serverDays.isEmpty
        ? base.days
        : serverDays
            .whereType<Map<String, dynamic>>()
            .map(_parseDay)
            .toList();

    return GeneratedItinerary(
      id: id,
      origin: base.origin,
      destination: base.destination,
      startDate: base.startDate,
      endDate: base.endDate,
      travellers: base.travellers,
      estimatedBudgetInr: estimated,
      routeScore: routeScore,
      safetyIndicator: safety,
      rootsScore: rootsScore,
      days: days,
      recommendedPlaces: base.recommendedPlaces,
      recommendedExperiences: base.recommendedExperiences,
      recommendedStay: base.recommendedStay,
      recommendedGuide: base.recommendedGuide,
      primaryRoute: base.primaryRoute,
      alternativeRoutes: base.alternativeRoutes,
      explanations: explanations.isEmpty ? base.explanations : explanations,
    );
  }

  ItineraryDay _parseDay(Map<String, dynamic> m) {
    final date = DateTime.tryParse(m['date'] as String? ?? '') ??
        DateTime.now();
    final items = ((m['itineraryItems'] as List?) ??
            (m['items'] as List?) ??
            const [])
        .whereType<Map<String, dynamic>>()
        .map((it) => ApiDtos.parseItineraryItem(it, date))
        .toList();
    return ItineraryDay(date: date, activities: items);
  }

  SafetyIndicator _parseSafetyIndicator(String? v, SafetyIndicator fallback) {
    switch (v?.toUpperCase()) {
      case 'HIGH':
        return SafetyIndicator.high;
      case 'MODERATE':
      case 'MEDIUM':
        return SafetyIndicator.moderate;
      case 'CAUTION':
      case 'LOW':
        return SafetyIndicator.caution;
      default:
        return fallback;
    }
  }
}
