import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/safe_parse.dart';
import '../mock/mock_destinations.dart';
import '../models/destination.dart';

/// Fetches destinations & places, either from the Node backend or from
/// in-memory demo data if we're in mock/offline mode.
///
/// **Resilience**: any network failure OR bad-shape response (JSON, missing
/// field, wrong type) falls back to the mock corpus — the UI is never
/// stranded with an error state.
class DestinationsRepository {
  final ApiClient? api;
  final bool live;

  const DestinationsRepository({this.api, this.live = false});

  Future<List<Destination>> list({String? city, String? category}) async {
    final api = this.api;
    if (!live || api == null) return MockDestinations.destinations;
    try {
      final r = await api.getList('/destinations', query: {
        'city': ?city,
        'category': ?category,
        'limit': 20,
      });
      final parsed = safeParseList(r.data, ApiDtos.parseDestination,
          tag: 'destinations');
      return parsed.isEmpty ? MockDestinations.destinations : parsed;
    } catch (_) {
      return MockDestinations.destinations;
    }
  }

  Future<Destination?> byIdOrSlug(String idOrSlug) async {
    final api = this.api;
    if (!live || api == null) {
      try {
        return MockDestinations.byId(idOrSlug);
      } catch (_) {
        return null;
      }
    }
    try {
      final data = await api.getData('/destinations/$idOrSlug');
      if (data is! Map<String, dynamic>) return null;
      return ApiDtos.parseDestination(data);
    } catch (_) {
      return null;
    }
  }

  Future<List<PlaceOfInterest>> placesFor(String destinationIdOrSlug) async {
    final api = this.api;
    if (!live || api == null) {
      // Mock places are Varkala-only; that's the demo scenario.
      return MockDestinations.varkalaPlaces;
    }
    try {
      final r = await api
          .getList('/destinations/$destinationIdOrSlug/experiences');
      final parsed = safeParseList(r.data, ApiDtos.parsePlace, tag: 'places');
      return parsed.isEmpty ? MockDestinations.varkalaPlaces : parsed;
    } catch (_) {
      return MockDestinations.varkalaPlaces;
    }
  }
}
