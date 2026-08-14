import 'package:uuid/uuid.dart';

import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/safe_parse.dart';
import '../mock/mock_destinations.dart';
import '../mock/mock_experiences.dart';
import '../mock/mock_guides.dart';
import '../mock/mock_stays.dart';
import '../models/guide.dart';
import '../models/itinerary.dart';
import '../models/route_option.dart';
import '../models/tourist_preferences.dart';
import '../models/trip.dart';

/// All trip-scoped writes to the Node backend. When the app is in
/// mock/offline mode this is a no-op — the local [TripRepository] still
/// holds them in memory.
class TripsApiRepository {
  final ApiClient? api;
  final bool live;

  const TripsApiRepository({this.api, this.live = false});

  /// `POST /trips`. Returns the server-issued trip id + the pre-populated
  /// `tripDays` (so we know their server ids for later bulk-item calls).
  Future<({String? id, List<TripDayServer> days})> createTrip(
      TripRequest request) async {
    final api = this.api;
    if (!live || api == null) return (id: null, days: const <TripDayServer>[]);
    try {
      final data = await api.post('/trips', body: {
        'origin': request.origin,
        'destination': request.destination,
        'startDate': request.startDate.toIso8601String(),
        'endDate': request.endDate.toIso8601String(),
        'travellerCount': request.travellers,
        'budget': request.budgetInr,
        'travelStyle': _travelStyle(request),
        'transportPreference': _transport(request),
      });
      final map = data as Map<String, dynamic>?;
      final id = map?['id'] as String?;
      final days = safeParseList<TripDayServer>(
        _asList(map?['tripDays']),
        (d) => TripDayServer(
          id: (d['id'] as String?) ?? '',
          dayNumber: ((d['dayNumber'] as num?) ?? 1).toInt(),
          date: DateTime.tryParse(d['date'] as String? ?? '') ??
              DateTime.now(),
        ),
        tag: 'trip_days',
      );
      return (id: id, days: days);
    } catch (_) {
      return (id: null, days: const <TripDayServer>[]);
    }
  }

  /// `POST /trips/:tripId/items/bulk` — persist the client-generated itinerary
  /// in a single transaction. Falls through silently when offline.
  Future<void> bulkAddItems({
    required String tripId,
    required List<Map<String, Object?>> items,
  }) async {
    final api = this.api;
    if (!live || api == null || items.isEmpty) return;
    try {
      await api.post('/trips/$tripId/items/bulk', body: {'items': items});
    } catch (_) {
      // Silent — activity edits still work locally.
    }
  }

  /// Convenience: convert client-side [GeneratedItinerary] into the bulk
  /// payload shape the backend expects. Requires a map from *client* day
  /// index → *server* day id (returned by [createTrip]).
  List<Map<String, Object?>> itineraryToBulkPayload({
    required GeneratedItinerary itinerary,
    required List<TripDayServer> serverDays,
  }) {
    if (serverDays.isEmpty) return const [];
    final byDayNumber = {for (final d in serverDays) d.dayNumber: d};
    final out = <Map<String, Object?>>[];
    for (var dayIdx = 0; dayIdx < itinerary.days.length; dayIdx++) {
      final serverDay = byDayNumber[dayIdx + 1];
      if (serverDay == null) continue;
      final activities = itinerary.days[dayIdx].activities;
      for (var i = 0; i < activities.length; i++) {
        final a = activities[i];
        out.add({
          'tripDayId': serverDay.id,
          'title': a.title,
          'description': a.subtitle,
          'startTime':
              '${a.time.hour.toString().padLeft(2, '0')}:${a.time.minute.toString().padLeft(2, '0')}',
          'durationMinutes': a.duration.inMinutes,
          'estimatedCost': a.approxCostInr,
          'latitude': ?a.lat,
          'longitude': ?a.lng,
          'orderIndex': i,
        });
      }
    }
    return out;
  }

  /// `PATCH /itinerary/items/:id` — best-effort mark-visited sync.
  Future<void> updateItemStatus({
    required String itemId,
    required bool visited,
  }) async {
    final api = this.api;
    if (!live || api == null) return;
    try {
      await api.patch('/itinerary/items/$itemId',
          body: {'status': visited ? 'VISITED' : 'PLANNED'});
    } catch (_) {
      // fall through
    }
  }

  /// `GET /trips` — full trip list for the signed-in user. Returned trips
  /// carry their nested tripDays + itineraryItems; we translate them back
  /// into the client's [Trip] shape.
  ///
  /// Places / stays / guide slots on each trip are hydrated from mock data
  /// today (the backend doesn't include them on the list response). When it
  /// does, drop the mock fill-ins.
  Future<List<Trip>> listTrips() async {
    final api = this.api;
    if (!live || api == null) return const [];
    try {
      final r = await api.getList('/trips');
      return safeParseList(r.data, _parseTripSummary, tag: 'trips');
    } catch (_) {
      return const [];
    }
  }

  /// `GET /trips/:tripId/itinerary` — full day-by-day breakdown, used when
  /// the user opens a trip we only have a summary of.
  Future<GeneratedItinerary?> fetchItinerary(Trip base) async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.getData('/trips/${base.id}/itinerary');
      final raw = data is List
          ? data
          : (data is Map<String, dynamic> ? data['tripDays'] : null);
      final days = safeParseList(_asList(raw), _parseDayWithItems,
          tag: 'itinerary_days');
      if (days.isEmpty) return null;
      return base.itinerary.copyWith(days: days);
    } catch (_) {
      return null;
    }
  }

  /// `POST /trips/:tripId/items` — add a single itinerary activity. Returns
  /// the server-issued item id, or null on failure.
  Future<String?> addItem({
    required String tripId,
    required String tripDayId,
    required ItineraryActivity activity,
    required int orderIndex,
  }) async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.post('/trips/$tripId/items', body: {
        'tripDayId': tripDayId,
        'title': activity.title,
        'description': activity.subtitle,
        'startTime': _hhmm(activity.time),
        'durationMinutes': activity.duration.inMinutes,
        'estimatedCost': activity.approxCostInr,
        'latitude': ?activity.lat,
        'longitude': ?activity.lng,
        'orderIndex': orderIndex,
      });
      final map = data as Map<String, dynamic>?;
      return map?['id'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// `DELETE /itinerary/items/:id`.
  Future<bool> deleteItem(String itemId) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.delete('/itinerary/items/$itemId');
      return true;
    } catch (_) {
      return false;
    }
  }

  /// `PATCH /itinerary/items/:id` — edit fields like title/description/time.
  Future<bool> editItem({
    required String itemId,
    String? title,
    String? description,
    DateTime? startTime,
    int? durationMinutes,
  }) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.patch('/itinerary/items/$itemId', body: {
        'title': ?title,
        'description': ?description,
        'startTime': ?(startTime != null ? _hhmm(startTime) : null),
        'durationMinutes': ?durationMinutes,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// `POST /reviews` with the multi-dimensional ratings body the backend
  /// now accepts. Averages are computed server-side for compatibility.
  Future<bool> postReview({
    required String tripId,
    String? guideId,
    String? destinationId,
    String? experienceId,
    String? accommodationId,
    required Map<String, int> ratings,
    required String comment,
  }) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.post('/reviews', body: {
        'tripId': tripId,
        'guideId': ?guideId,
        'destinationId': ?destinationId,
        'experienceId': ?experienceId,
        'accommodationId': ?accommodationId,
        'ratings': ratings,
        'comment': comment,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// `POST /trips/:tripId/share` — sends the trip link to the given trusted
  /// contact ids. Server handles SMS/email dispatch.
  Future<bool> shareTrip({
    required String tripId,
    required List<String> contactIds,
  }) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.post('/trips/$tripId/share',
          body: {'contactIds': contactIds});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Parses a summary-level trip row from `GET /trips`. Backend returns
  /// `tripDays` inline (with `itineraryItems`), so we hydrate a full
  /// [GeneratedItinerary] from it. Places / stay / guide are still filled
  /// in from mocks — see [BACKEND_REQUESTS.md] §2.1 for the follow-up.
  Trip _parseTripSummary(Map<String, dynamic> m) {
    final origin = (m['origin'] as String?) ?? 'Bangalore';
    final destination = (m['destination'] as String?) ?? 'Varkala';
    final start = DateTime.tryParse(m['startDate'] as String? ?? '') ??
        DateTime.now();
    final end = DateTime.tryParse(m['endDate'] as String? ?? '') ??
        start.add(const Duration(days: 2));

    final days = _asList(m['tripDays'])
        .whereType<Map<String, dynamic>>()
        .map(_parseDayWithItems)
        .toList();

    final safety = SafetyPreferences(
      avoidIsolatedLocations:
          _asBool(m['avoidIsolatedLocations']) ?? true,
      avoidLateNightTravel:
          _asBool(m['avoidLateNightTravel']) ?? true,
      preferVerifiedGuides:
          _asBool(m['preferVerifiedGuides']) ?? true,
      preferWomenGuides: _asBool(m['preferWomenGuides']) ?? false,
    );

    final request = TripRequest(
      origin: origin,
      destination: destination,
      startDate: start,
      endDate: end,
      travellers: (m['travellerCount'] as int?) ?? 1,
      travelStyle: _travelStyleFrom(m['travelStyle'] as String?),
      interests:
          _asList(m['interests']).whereType<String>().toList(),
      budgetInr: ((m['budget'] as num?) ?? 0).round(),
      transport: _transportFrom(m['transportPreference'] as String?),
      routePreference:
          (m['routePreference'] as String?)?.toLowerCase() ?? 'balanced',
      safety: safety,
    );

    final itinerary = GeneratedItinerary(
      id: (m['id'] as String?) ?? const Uuid().v4(),
      origin: origin,
      destination: destination,
      startDate: start,
      endDate: end,
      travellers: request.travellers,
      estimatedBudgetInr:
          ((m['estimatedBudgetInr'] as num?) ?? request.budgetInr).round(),
      routeScore: (m['routeScore'] as int?) ?? 85,
      safetyIndicator: _safetyFrom(m['safetyIndicator'] as String?),
      rootsScore: (m['rootsScore'] as int?) ?? 85,
      days: days.isEmpty ? _emptyDays(start, end) : days,
      recommendedPlaces:
          MockDestinations.varkalaPlaces.take(4).toList(),
      recommendedExperiences: MockExperiences.all.take(3).toList(),
      recommendedStay: MockStays.all.first,
      recommendedGuide: _fallbackGuideMatch(),
      primaryRoute: _placeholderRoute(),
      alternativeRoutes: const [],
      explanations:
          _asList(m['explanations']).whereType<String>().toList(),
    );

    return Trip(
      id: itinerary.id,
      userId: (m['userId'] as String?) ?? 'me',
      request: request,
      itinerary: itinerary,
      status: _tripStatus(m['status'] as String?),
      createdAt: DateTime.tryParse(m['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  ItineraryDay _parseDayWithItems(Map<String, dynamic> m) {
    final date = DateTime.tryParse(m['date'] as String? ?? '') ??
        DateTime.now();
    final rawItems = m['itineraryItems'] ?? m['items'];
    final items = _asList(rawItems)
        .whereType<Map<String, dynamic>>()
        .map((it) => ApiDtos.parseItineraryItem(it, date))
        .toList();
    return ItineraryDay(
      serverId: m['id'] as String?,
      date: date,
      activities: items,
    );
  }

  List<ItineraryDay> _emptyDays(DateTime start, DateTime end) {
    final n = end.difference(start).inDays.clamp(1, 30) + 1;
    return List.generate(
      n,
      (i) => ItineraryDay(
        date: start.add(Duration(days: i)),
        activities: const [],
      ),
    );
  }

  String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  bool? _asBool(Object? v) =>
      v is bool ? v : (v is String ? v == 'true' : null);

  /// Coerces JSON values into a List, tolerating the backend serialising
  /// a comma/semicolon/newline-separated string for what should have been
  /// an array. Returns const [] for null or unrecognised shapes.
  List<dynamic> _asList(Object? v) {
    if (v is List) return v;
    if (v is String) {
      if (v.trim().isEmpty) return const [];
      return v
          .split(RegExp(r'[\n;,]+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return const [];
  }

  TravelStyle _travelStyleFrom(String? s) => switch (s) {
        'COUPLE' => TravelStyle.couple,
        'FAMILY' => TravelStyle.family,
        'FRIENDS' => TravelStyle.friends,
        'GROUP' => TravelStyle.group,
        _ => TravelStyle.solo,
      };

  TransportPref _transportFrom(String? s) => switch (s) {
        'BUS' => TransportPref.bus,
        'CAR' => TransportPref.car,
        'BIKE' => TransportPref.bike,
        'PUBLIC_TRANSPORT' => TransportPref.publicTransport,
        'WALKING' => TransportPref.walking,
        _ => TransportPref.train,
      };

  SafetyIndicator _safetyFrom(String? s) => switch ((s ?? '').toUpperCase()) {
        'MODERATE' || 'MEDIUM' => SafetyIndicator.moderate,
        'CAUTION' || 'LOW' => SafetyIndicator.caution,
        _ => SafetyIndicator.high,
      };

  TripStatus _tripStatus(String? s) => switch ((s ?? '').toLowerCase()) {
        'active' => TripStatus.active,
        'completed' => TripStatus.completed,
        'cancelled' => TripStatus.cancelled,
        _ => TripStatus.planned,
      };

  GuideMatch _fallbackGuideMatch() {
    final g = MockGuides.all.first;
    return GuideMatch(
      guide: g,
      matchPercent: 88,
      reasons: const ['Recommended for you'],
    );
  }

  RouteOption _placeholderRoute() => const RouteOption(
        id: 'route_placeholder',
        mode: RouteMode.balanced,
        totalDuration: Duration(hours: 15, minutes: 30),
        distanceKm: 815,
        totalCostInr: 1450,
        routeScore: 85,
        safetyScore: 85,
        legs: [],
      );

  String _travelStyle(TripRequest r) => switch (r.travelStyle.name) {
        'couple' => 'COUPLE',
        'family' => 'FAMILY',
        'friends' => 'FRIENDS',
        'group' => 'GROUP',
        _ => 'SOLO',
      };

  String _transport(TripRequest r) => switch (r.transport.name) {
        'bus' => 'BUS',
        'car' => 'CAR',
        'bike' => 'BIKE',
        'publicTransport' => 'PUBLIC_TRANSPORT',
        'walking' => 'WALKING',
        _ => 'TRAIN',
      };
}

/// Minimal server-side trip day shape — enough to map client activities to
/// server ids for bulk creation.
class TripDayServer {
  final String id;
  final int dayNumber;
  final DateTime date;
  const TripDayServer({
    required this.id,
    required this.dayNumber,
    required this.date,
  });
}
