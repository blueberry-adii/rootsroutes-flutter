import 'package:shared_preferences/shared_preferences.dart';

/// Persists JWT access + refresh tokens across launches.
///
/// SharedPreferences is fine for a hackathon demo; swap for
/// flutter_secure_storage before production if you handle real user data.
class TokenStorage {
  static const _kAccess = 'rr.jwt.access';
  static const _kRefresh = 'rr.jwt.refresh';

  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccess, accessToken);
    await prefs.setString(_kRefresh, refreshToken);
  }

  Future<void> saveAccess(String accessToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccess, accessToken);
  }

  Future<String?> accessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kAccess);
  }

  Future<String?> refreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kRefresh);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccess);
    await prefs.remove(_kRefresh);
  }
}
