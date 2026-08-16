import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/api_exception.dart';
import '../api/safe_parse.dart';
import '../models/destination.dart';

/// Backend-only destinations repository. Throws [ApiException] on any
/// network / server failure so the UI can surface a retry state.
class DestinationsRepository {
  final ApiClient _api;

  const DestinationsRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  Future<List<Destination>> list({String? city, String? category}) async {
    final r = await _api.getList('/destinations', query: {
      'city': ?city,
      'category': ?category,
      'limit': 40,
    });
    return safeParseList(r.data, ApiDtos.parseDestination, tag: 'destinations');
  }

  Future<Destination?> byIdOrSlug(String idOrSlug) async {
    final data = await _api.getData('/destinations/$idOrSlug');
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        code: 'MALFORMED_RESPONSE',
        message: 'Destination response was not an object.',
      );
    }
    return ApiDtos.parseDestination(data);
  }

  Future<List<PlaceOfInterest>> placesFor(String destinationIdOrSlug) async {
    final r = await _api.getList('/destinations/$destinationIdOrSlug/experiences');
    return safeParseList(r.data, ApiDtos.parsePlace, tag: 'places');
  }
}
