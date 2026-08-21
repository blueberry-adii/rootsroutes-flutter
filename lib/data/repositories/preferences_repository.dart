import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../models/tourist_preferences.dart';

/// Backend-backed CRUD for tourist preferences. Backend-only:
///   • [fetch] returns null when the backend has no row yet (404) or on
///     any transport failure — HydrationService handles null as "keep the
///     local defaults".
///   • [save] returns true on success, false on any failure. The caller
///     (the `TouristPreferencesController` StateNotifier) uses fire-and-
///     forget writes so the UI isn't blocked.
class PreferencesRepository {
  final ApiClient _api;

  const PreferencesRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  Future<TouristPreferences?> fetch() async {
    try {
      final data = await _api.getData('/users/me/preferences');
      final map = data as Map<String, dynamic>?;
      if (map == null) return null;
      return ApiDtos.parsePreferences(map);
    } catch (_) {
      return null;
    }
  }

  Future<bool> save(TouristPreferences prefs) async {
    try {
      await _api.put('/users/me/preferences',
          body: ApiDtos.preferencesToBackend(prefs));
      return true;
    } catch (_) {
      return false;
    }
  }
}
