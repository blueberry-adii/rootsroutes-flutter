import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/safe_parse.dart';
import '../models/accommodation.dart';

/// Backend-only stays repository. Throws on any failure.
class StaysRepository {
  final ApiClient _api;

  const StaysRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  Future<List<Accommodation>> list({
    int? minPrice,
    int? maxPrice,
    bool? verified,
  }) async {
    final r = await _api.getList('/accommodations', query: {
      'minPrice': ?minPrice?.toString(),
      'maxPrice': ?maxPrice?.toString(),
      'verified': ?verified?.toString(),
      'limit': 40,
    });
    return safeParseList(r.data, ApiDtos.parseAccommodation, tag: 'accommodations');
  }
}
