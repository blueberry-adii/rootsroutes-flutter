import '../api/api_client.dart';
import '../api/safe_parse.dart';
import '../models/saved_place.dart';

/// `POST/GET/DELETE /saved` — a small helper that hides envelope-parsing.
/// When offline: returns empty and short-circuits writes.
class SavedPlacesRepository {
  final ApiClient? api;
  final bool live;

  const SavedPlacesRepository({this.api, this.live = false});

  Future<List<SavedPlace>> list() async {
    final api = this.api;
    if (!live || api == null) return const [];
    try {
      final r = await api.getList('/saved');
      return safeParseList(r.data, _parse, tag: 'saved_places');
    } catch (_) {
      return const [];
    }
  }

  /// Returns the created row id, or null on failure/offline.
  Future<String?> save({
    String? destinationId,
    String? experienceId,
    String? accommodationId,
  }) async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.post('/saved', body: {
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
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.delete('/saved/$savedId');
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
