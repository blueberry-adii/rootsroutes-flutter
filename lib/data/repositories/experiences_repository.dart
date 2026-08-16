import '../api/api_client.dart';
import '../api/safe_parse.dart';
import '../models/experience.dart';

/// Backend-only experiences repository. Throws on any failure.
class ExperiencesRepository {
  final ApiClient _api;

  const ExperiencesRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  Future<List<LocalExperience>> list({String? category}) async {
    final r = await _api.getList('/experiences', query: {
      'category': ?category,
      'limit': 40,
    });
    return safeParseList(r.data, _parse, tag: 'experiences');
  }

  LocalExperience _parse(Map<String, dynamic> m) {
    return LocalExperience(
      id: (m['id'] as String?) ?? '',
      name: (m['name'] as String?) ?? 'Experience',
      category: (m['category'] as String?) ?? 'Local experience',
      provider:
          (m['providerName'] as String?) ?? (m['provider'] as String?) ?? 'Local host',
      imageUrl: (m['imageUrl'] as String?) ?? '',
      duration: Duration(
        minutes: ((m['durationMinutes'] as num?) ??
                (m['duration'] as num?) ??
                60)
            .toInt(),
      ),
      priceInr: ((m['price'] as num?) ?? (m['priceInr'] as num?) ?? 0).round(),
      rating: ((m['rating'] as num?) ?? 4.5).toDouble(),
      rootsScore: ((m['rootsScore'] as num?) ?? 80).toInt(),
      description: (m['description'] as String?) ?? '',
    );
  }
}
