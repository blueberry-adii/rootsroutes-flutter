import 'dart:async';

import '../../data/api/api_client.dart';
import '../../data/api/api_dtos.dart';
import '../../data/api/api_exception.dart';
import '../../data/api/token_storage.dart';
import '../../data/models/user_profile.dart';
import 'auth_service.dart';

/// Real backend-backed auth service. Wraps `/auth/*` endpoints from Backend.md.
class HttpAuthService implements AuthService {
  final ApiClient _api;
  final TokenStorage _tokens;
  final _controller = StreamController<UserProfile?>.broadcast();
  UserProfile? _current;

  HttpAuthService(this._api, this._tokens);

  @override
  UserProfile? get currentUser => _current;

  @override
  Stream<UserProfile?> authStateChanges() => _controller.stream;

  /// Hydrates the current user from a stored access token, if any.
  /// Call once at app startup so refreshed launches skip the sign-in page.
  Future<UserProfile?> restore() async {
    final tok = await _tokens.accessToken();
    if (tok == null || tok.isEmpty) return null;
    try {
      final data = await _api.getData('/auth/me');
      final user = ApiDtos.parseUser(
          (data as Map<String, dynamic>)['user'] as Map<String, dynamic>);
      _current = user;
      _controller.add(user);
      return user;
    } on ApiException {
      await _tokens.clear();
      return null;
    }
  }

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final data = await _api.post('/auth/login',
        body: {'email': email, 'password': password});
    final map = data as Map<String, dynamic>;
    await _tokens.save(
      accessToken: map['accessToken'] as String,
      refreshToken: map['refreshToken'] as String,
    );
    final user = ApiDtos.parseUser(map['user'] as Map<String, dynamic>);
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<UserProfile> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? phone,
  }) async {
    await _api.post('/auth/register', body: {
      'email': email,
      'password': password,
      'name': name,
      // Backend validates E.164 and returns INVALID_PHONE if malformed.
      // The sign-up form enforces the same regex, so this is safe.
      'phone': phone ?? '+910000000000',
      'role': ApiDtos.userRoleToBackend(role),
    });
    // Backend register does NOT return tokens per the spec, so immediately
    // sign in with the same credentials to get the token pair.
    return signInWithEmail(email: email, password: password);
  }

  @override
  Future<void> signOut() async {
    try {
      await _api.post('/auth/logout');
    } on ApiException {
      // Even if the server call fails, we still wipe local state below.
    }
    await _tokens.clear();
    _current = null;
    _controller.add(null);
  }
}
