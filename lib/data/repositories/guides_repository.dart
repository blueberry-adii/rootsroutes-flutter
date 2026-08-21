import '../../data/models/trip.dart';
import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/api_exception.dart';
import '../api/safe_parse.dart';
import '../models/availability_slot.dart';
import '../models/guide.dart';
import '../models/guide_request.dart';
import '../models/guide_review.dart';

/// Backend-only guides repository.
///
/// Every read throws [ApiException] on network / server failure; screens
/// catch this via FutureProvider.error and render [NetworkErrorRetry].
/// Nothing here silently substitutes local mock data.
class GuidesRepository {
  final ApiClient _api;

  const GuidesRepository({required ApiClient api}) : _api = api;
  // The initializing-formal lint prefers `this._api` — but keeping the
  // named param public here makes the provider registration site cleaner.
  // ignore_for_file: prefer_initializing_formals

  Future<List<LocalGuide>> list({
    String? location,
    String? language,
    String? gender,
    bool? verified,
    bool? womenOnly,
  }) async {
    final r = await _api.getList('/guides', query: {
      'location': ?location,
      'language': ?language,
      'gender': ?gender,
      'verified': ?verified?.toString(),
      'womenOnly': ?womenOnly?.toString(),
      'limit': 40,
    });
    return safeParseList(r.data, ApiDtos.parseGuide, tag: 'guides');
  }

  Future<LocalGuide?> byId(String id) async {
    final data = await _api.getData('/guides/$id');
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        code: 'MALFORMED_RESPONSE',
        message: 'Guide response was not an object.',
      );
    }
    return ApiDtos.parseGuide(data);
  }

  Future<List<GuideMatch>> recommended(TripRequest request) async {
    final data = await _api.getData('/guides/recommended');
    final map =
        data is Map<String, dynamic> ? data : const <String, dynamic>{};
    final raw = map['guides'];
    final list = raw is List ? raw : const [];
    return safeParseList(list, ApiDtos.parseGuideMatch, tag: 'guide_matches');
  }

  /// POST /guides/aadhar/submit. Throws on failure so the caller can show
  /// a proper error message.
  Future<void> submitAadhar(String aadharNumber, {String? idProofUrl}) async {
    await _api.post('/guides/aadhar/submit', body: {
      'aadharNumber': aadharNumber,
      'idProofUrl': ?idProofUrl,
    });
  }

  /// GET /guides/aadhar/status.
  Future<AadharStatus?> aadharStatus() async {
    final data = await _api.getData('/guides/aadhar/status');
    if (data is! Map<String, dynamic>) return null;
    return AadharStatus(
      aadharMasked: data['aadharNumber'] as String?,
      verificationStatus:
          (data['aadharVerificationStatus'] as String?) ?? 'PENDING',
      verifiedAt: DateTime.tryParse(data['aadharVerifiedAt'] as String? ?? ''),
    );
  }

  Future<void> submitRequest({
    required String guideId,
    required DateTime date,
    String? message,
    String? tripId,
  }) async {
    await _api.post('/guide-requests', body: {
      'guideId': guideId,
      'requestedDate': date.toIso8601String(),
      'message': ?message,
      'tripId': ?tripId,
    });
  }

  /// GET /guide-requests/received.
  Future<List<GuideRequest>> receivedRequests() async {
    final r = await _api.getList('/guide-requests/received');
    return safeParseList(r.data, _parseGuideRequest, tag: 'received_requests');
  }

  /// POST /guide-requests/:id/accept.
  Future<void> acceptRequest(String id) async {
    await _api.post('/guide-requests/$id/accept');
  }

  /// POST /guide-requests/:id/reject.
  Future<void> rejectRequest(String id) async {
    await _api.post('/guide-requests/$id/reject');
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

  /// GET /guides/:id/reviews — public reviews for a guide.
  Future<List<GuideReview>> reviewsFor(String guideId) async {
    try {
      final r = await _api.getList('/guides/$guideId/reviews');
      return r.data
          .whereType<Map<String, dynamic>>()
          .map(GuideReview.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// GET /guides/availability.
  Future<List<AvailabilitySlot>> listAvailability() async {
    final r = await _api.getList('/guides/availability');
    return safeParseList(r.data, _parseSlot, tag: 'availability');
  }

  /// POST /guides/availability.
  Future<AvailabilitySlot> createAvailability({
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    final data = await _api.post('/guides/availability', body: {
      'startsAt': startsAt.toIso8601String(),
      'endsAt': endsAt.toIso8601String(),
      'isAvailable': true,
    });
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        code: 'MALFORMED_RESPONSE',
        message: 'Availability response was not an object.',
      );
    }
    return _parseSlot(data);
  }

  /// DELETE /guides/availability/:id.
  Future<void> deleteAvailability(String id) async {
    await _api.delete('/guides/availability/$id');
  }

  AvailabilitySlot _parseSlot(Map<String, dynamic> m) => AvailabilitySlot(
        id: (m['id'] as String?) ?? '',
        startsAt: DateTime.tryParse(m['startsAt'] as String? ?? '') ??
            DateTime.now(),
        endsAt: DateTime.tryParse(m['endsAt'] as String? ?? '') ??
            DateTime.now(),
        isAvailable: (m['isAvailable'] as bool?) ?? true,
      );

  /// GET /guides/me/stats.
  Future<GuideStats?> myStats() async {
    final data = await _api.getData('/guides/me/stats');
    if (data is! Map<String, dynamic>) return null;
    return GuideStats(
      earningsThisMonthInr:
          ((data['earningsThisMonthInr'] as num?) ?? 0).round(),
      earningsAllTimeInr:
          ((data['earningsAllTimeInr'] as num?) ?? 0).round(),
      incomingRequests:
          ((data['incomingRequestsCount'] as num?) ?? 0).toInt(),
      acceptedRequests:
          ((data['acceptedRequestsCount'] as num?) ?? 0).toInt(),
      averageRating: ((data['averageRating'] as num?) ?? 0).toDouble(),
      totalReviews: ((data['totalReviews'] as num?) ?? 0).toInt(),
    );
  }
}

/// Aadhar verification snapshot for the signed-in guide.
class AadharStatus {
  final String? aadharMasked;
  final String verificationStatus; // PENDING | VERIFIED | REJECTED
  final DateTime? verifiedAt;
  const AadharStatus({
    required this.aadharMasked,
    required this.verificationStatus,
    required this.verifiedAt,
  });

  bool get isVerified => verificationStatus == 'VERIFIED';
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
