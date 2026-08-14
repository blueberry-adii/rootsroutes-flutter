import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../models/tourist_preferences.dart';

/// Backend-backed CRUD for tourist preferences.
///
/// Falls back to `null` on read and silent no-op on write when the API is
/// unavailable — callers should keep local state as the source of truth
/// until a successful round-trip.
class PreferencesRepository {
  final ApiClient? api;
  final bool live;

  const PreferencesRepository({this.api, this.live = false});

  /// `GET /users/me/preferences`. Returns null when offline or missing
  /// (backend returns 404 for users who never set preferences).
  Future<TouristPreferences?> fetch() async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.getData('/users/me/preferences');
      final map = data as Map<String, dynamic>?;
      if (map == null) return null;
      return ApiDtos.parsePreferences(map);
    } catch (_) {
      return null;
    }
  }

  /// `PUT /users/me/preferences`. Returns true on success.
  Future<bool> save(TouristPreferences prefs) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.put('/users/me/preferences',
          body: ApiDtos.preferencesToBackend(prefs));
      return true;
    } catch (_) {
      return false;
    }
  }
}
