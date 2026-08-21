import '../api/api_client.dart';
import '../api/safe_parse.dart';
import '../models/saved_place.dart';

/// `POST/GET/DELETE /saved` — small helper that hides envelope-parsing.
/// Backend-only: returns empty / null / false on any transport failure.
class SavedPlacesRepository {
  final ApiClient _api;

  const SavedPlacesRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  Future<List<SavedPlace>> list() async {
    try {
      final r = await _api.getList('/saved');
      return safeParseList(r.data, _parse, tag: 'saved_places');
    } catch (_) {
      return const [];
    }
  }

  Future<String?> save({
    String? destinationId,
    String? experienceId,
    String? accommodationId,
  }) async {
    try {
      final data = await _api.post('/saved', body: {
        'destinationId': ?destinationId,
        'experienceId': ?experienceId,
        'accommodationId': ?accommodationId,
      });
      final map = data as Map<String, dynamic>?;
      return map?['id'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<bool> remove(String savedId) async {
    try {
      await _api.delete('/saved/$savedId');
      return true;
    } catch (_) {
      return false;
    }
  }

  SavedPlace _parse(Map<String, dynamic> m) {
    // Backend populates whichever target it was created against; we surface
    // whichever id/name/image is present.
    final dest = m['destination'] as Map<String, dynamic>?;
    final exp = m['experience'] as Map<String, dynamic>?;
    final acc = m['accommodation'] as Map<String, dynamic>?;
    final (kind, targetId, targetName, imageUrl) = () {
      if (dest != null) {
        return (
          SavedTargetKind.destination,
          dest['id'] as String? ?? '',
          dest['name'] as String?,
          dest['imageUrl'] as String?,
        );
      }
      if (exp != null) {
        return (
          SavedTargetKind.experience,
          exp['id'] as String? ?? '',
          exp['name'] as String?,
          exp['imageUrl'] as String?,
        );
      }
      if (acc != null) {
        return (
          SavedTargetKind.accommodation,
          acc['id'] as String? ?? '',
          acc['name'] as String?,
          acc['imageUrl'] as String?,
        );
      }
      return (
        SavedTargetKind.destination,
        (m['destinationId'] as String?) ??
            (m['experienceId'] as String?) ??
            (m['accommodationId'] as String?) ??
            '',
        null as String?,
        null as String?,
      );
    }();
    return SavedPlace(
      id: m['id'] as String? ?? '',
      kind: kind,
      targetId: targetId,
      targetName: targetName,
      imageUrl: imageUrl,
      createdAt: DateTime.tryParse(m['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
