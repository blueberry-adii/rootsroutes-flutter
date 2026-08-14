import '../../data/models/trip.dart';
import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/safe_parse.dart';
import '../mock/mock_guides.dart';
import '../models/availability_slot.dart';
import '../models/guide.dart';
import '../models/guide_request.dart';

class GuidesRepository {
  final ApiClient? api;
  final bool live;

  const GuidesRepository({this.api, this.live = false});

  Future<List<LocalGuide>> list({
    String? location,
    String? language,
    String? gender,
    bool? verified,
  }) async {
    final api = this.api;
    if (!live || api == null) return MockGuides.all;
    try {
      final r = await api.getList('/guides', query: {
        'location': ?location,
        'language': ?language,
        'gender': ?gender,
        'verified': ?verified?.toString(),
        'limit': 20,
      });
      final parsed =
          safeParseList(r.data, ApiDtos.parseGuide, tag: 'guides');
      return parsed.isEmpty ? MockGuides.all : parsed;
    } catch (_) {
      return MockGuides.all;
    }
  }

  Future<LocalGuide?> byId(String id) async {
    final api = this.api;
    if (!live || api == null) {
      try {
        return MockGuides.byId(id);
      } catch (_) {
        return null;
      }
    }
    try {
      final data = await api.getData('/guides/$id');
      if (data is! Map<String, dynamic>) return null;
      return ApiDtos.parseGuide(data);
    } catch (_) {
      return null;
    }
  }

  Future<List<GuideMatch>> recommended(TripRequest request) async {
    final api = this.api;
    if (!live || api == null) return _mockRank(request);
    try {
      final data = await api.getData('/guides/recommended');
      final map =
          data is Map<String, dynamic> ? data : const <String, dynamic>{};
      final raw = map['guides'];
      final list = raw is List ? raw : const [];
      final parsed =
          safeParseList(list, ApiDtos.parseGuideMatch, tag: 'guide_matches');
      return parsed.isEmpty ? _mockRank(request) : parsed;
    } catch (_) {
      return _mockRank(request);
    }
  }

  Future<void> submitRequest({
    required String guideId,
    required DateTime date,
    String? message,
    String? tripId,
  }) async {
    final api = this.api;
    if (!live || api == null) return;
    try {
      await api.post('/guide-requests', body: {
        'guideId': guideId,
        'requestedDate': date.toIso8601String(),
        'message': ?message,
        'tripId': ?tripId,
      });
    } catch (_) {
      // Silent — the notification the app already emits makes success
      // vs. failure ambiguous; a friendly-error surface is at the caller.
    }
  }

  /// `GET /guide-requests/received` — incoming requests for the signed-in
  /// guide, most recent first. Empty on any failure.
  Future<List<GuideRequest>> receivedRequests() async {
    final api = this.api;
    if (!live || api == null) return const [];
    try {
      final r = await api.getList('/guide-requests/received');
      return safeParseList(r.data, _parseGuideRequest,
          tag: 'received_requests');
    } catch (_) {
      return const [];
    }
  }

  /// `POST /guide-requests/:id/accept`.
  Future<bool> acceptRequest(String id) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.post('/guide-requests/$id/accept');
      return true;
    } catch (_) {
      return false;
    }
  }

  /// `POST /guide-requests/:id/reject`.
  Future<bool> rejectRequest(String id) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.post('/guide-requests/$id/reject');
      return true;
    } catch (_) {
      return false;
    }
  }

  GuideRequest _parseGuideRequest(Map<String, dynamic> m) {
    final tourist = m['tourist'] is Map
        ? (m['tourist'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final trip = m['trip'] is Map
        ? (m['trip'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    return GuideRequest(
      id: (m['id'] as String?) ?? '',
      touristName: (tourist['name'] as String?) ?? 'Traveler',
      touristAvatar: tourist['profileImage'] as String?,
      requestedDate:
          DateTime.tryParse(m['requestedDate'] as String? ?? '') ??
              DateTime.now(),
      message: m['message'] as String?,
      status: guideRequestStatusFrom(m['status'] as String?),
      tripOrigin: trip['origin'] as String?,
      tripDestination: trip['destination'] as String?,
      tripStart: DateTime.tryParse(trip['startDate'] as String? ?? ''),
      tripEnd: DateTime.tryParse(trip['endDate'] as String? ?? ''),
    );
  }

  /// `GET /guides/availability` — current availability window list for the
  /// signed-in guide. Empty on failure.
  Future<List<AvailabilitySlot>> listAvailability() async {
    final api = this.api;
    if (!live || api == null) return const [];
    try {
      final r = await api.getList('/guides/availability');
      return safeParseList(r.data, _parseSlot, tag: 'availability');
    } catch (_) {
      return const [];
    }
  }

  /// `POST /guides/availability` — create a slot. Returns the server-issued
  /// row, or null on failure/offline.
  Future<AvailabilitySlot?> createAvailability({
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.post('/guides/availability', body: {
        'startsAt': startsAt.toIso8601String(),
        'endsAt': endsAt.toIso8601String(),
        'isAvailable': true,
      });
      if (data is! Map<String, dynamic>) return null;
      return _parseSlot(data);
    } catch (_) {
      return null;
    }
  }

  /// `DELETE /guides/availability/:id`.
  Future<bool> deleteAvailability(String id) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.delete('/guides/availability/$id');
      return true;
    } catch (_) {
      return false;
    }
  }

  AvailabilitySlot _parseSlot(Map<String, dynamic> m) => AvailabilitySlot(
        id: (m['id'] as String?) ?? '',
        startsAt: DateTime.tryParse(m['startsAt'] as String? ?? '') ??
            DateTime.now(),
        endsAt: DateTime.tryParse(m['endsAt'] as String? ?? '') ??
            DateTime.now(),
        isAvailable: (m['isAvailable'] as bool?) ?? true,
      );

  /// `GET /guides/me/stats` — earnings, request counts, rating aggregates
  /// for the signed-in guide. Returns null when offline OR on parse error.
  Future<GuideStats?> myStats() async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.getData('/guides/me/stats');
      if (data is! Map<String, dynamic>) return null;
      return GuideStats(
        earningsThisMonthInr:
            ((data['earningsThisMonthInr'] as num?) ?? 0).round(),
        earningsAllTimeInr:
            ((data['earningsAllTimeInr'] as num?) ?? 0).round(),
        incomingRequests: ((data['incomingRequestsCount'] as num?) ?? 0).toInt(),
        acceptedRequests: ((data['acceptedRequestsCount'] as num?) ?? 0).toInt(),
        averageRating: ((data['averageRating'] as num?) ?? 0).toDouble(),
        totalReviews: ((data['totalReviews'] as num?) ?? 0).toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  // Fallback ranking that mirrors what MockGuideMatchingService returns.
  List<GuideMatch> _mockRank(TripRequest r) {
    final reasons = <String>[];
    return MockGuides.all
        .map((g) => GuideMatch(
              guide: g,
              matchPercent: 90 - MockGuides.all.indexOf(g) * 3,
              reasons: [
                ...reasons,
                if (g.isVerified) 'Verified',
                if (g.languages.contains('English')) 'Speaks your language',
                if (r.safety.preferWomenGuides && g.isWoman)
                  'Woman guide (per your preference)',
              ],
            ))
        .toList();
  }
}

/// Guide dashboard stats.
class GuideStats {
  final int earningsThisMonthInr;
  final int earningsAllTimeInr;
  final int incomingRequests;
  final int acceptedRequests;
  final double averageRating;
  final int totalReviews;

  const GuideStats({
    required this.earningsThisMonthInr,
    required this.earningsAllTimeInr,
    required this.incomingRequests,
    required this.acceptedRequests,
    required this.averageRating,
    required this.totalReviews,
  });
}
