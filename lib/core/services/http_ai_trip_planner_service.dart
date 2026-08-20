import '../../data/api/api_client.dart';
import '../../data/api/api_dtos.dart';
import '../../data/api/api_exception.dart';
import '../../data/models/itinerary.dart';
import '../../data/models/trip.dart';
import 'ai_trip_planner_service.dart';

/// Calls the Node backend's AI proxy (`POST /ai/generate-itinerary`).
/// Backend-only — throws [ApiException] on any network / server failure.
/// Callers must surface a retry state.
class HttpAiTripPlannerService implements AiTripPlannerService {
  final ApiClient _api;

  const HttpAiTripPlannerService(this._api);

  @override
  Future<GeneratedItinerary> generate(TripRequest request) async {
    final data = await _api.post(
      '/ai/generate-itinerary',
      body: request.toApiPayload(),
    );
    final map = data as Map<String, dynamic>?;
    if (map == null) {
      throw const ApiException(
        code: 'MALFORMED_RESPONSE',
        message: 'AI itinerary response was not an object.',
      );
    }
    return _parse(map, request);
  }

  /// Best-effort parser. Missing fields become nulls / sensible defaults;
  /// the UI degrades gracefully around missing recommendations.
  GeneratedItinerary _parse(Map<String, dynamic> map, TripRequest request) {
    final id = (map['id'] as String?) ??
        'trip_${DateTime.now().microsecondsSinceEpoch}';
    final estimated =
        ((map['estimatedBudgetInr'] as num?) ?? request.budgetInr).round();
    final routeScore = ((map['routeScore'] as num?) ?? 85).toInt();
    final rootsScore = ((map['rootsScore'] as num?) ?? 85).toInt();
    final safety = _parseSafetyIndicator(map['safetyIndicator'] as String?);

    final explanations = ((map['explanations'] as List?) ?? const [])
        .whereType<String>()
        .toList();

    final serverDays = (map['tripDays'] as List?) ?? const [];
    final days = serverDays
        .whereType<Map<String, dynamic>>()
        .map(_parseDay)
        .toList();

    return GeneratedItinerary(
      id: id,
      origin: request.origin,
      destination: request.destination,
      startDate: request.startDate,
      endDate: request.endDate,
      travellers: request.travellers,
      estimatedBudgetInr: estimated,
      routeScore: routeScore,
      safetyIndicator: safety,
      rootsScore: rootsScore,
      days: days.isEmpty ? _emptyDays(request) : days,
      explanations: explanations,
      source: map['source'] as String?,
    );
  }

  List<ItineraryDay> _emptyDays(TripRequest r) {
    final n = r.endDate.difference(r.startDate).inDays.clamp(1, 30) + 1;
    return List.generate(
      n,
      (i) => ItineraryDay(
        date: r.startDate.add(Duration(days: i)),
        activities: const [],
      ),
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

  SafetyIndicator _parseSafetyIndicator(String? v) {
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
        return SafetyIndicator.high;
    }
  }
}
