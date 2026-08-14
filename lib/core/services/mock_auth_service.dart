import 'dart:async';

import '../../data/models/user_profile.dart';
import 'auth_service.dart';

/// In-memory auth. Persists user records for the lifetime of the app process
/// so that signing in again returns the SAME role that was chosen at sign up.
///
/// Passwords are only length-checked (this is a hackathon demo).
class MockAuthService implements AuthService {
  final _controller = StreamController<UserProfile?>.broadcast();
  final Map<String, UserProfile> _users = {};
  UserProfile? _current;

  @override
  UserProfile? get currentUser => _current;

  @override
  Stream<UserProfile?> authStateChanges() => _controller.stream;

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (password.length < 4) {
      throw const FormatException('Password too short.');
    }
    final key = email.toLowerCase();
    final existing = _users[key];
    final profile = existing ??
        UserProfile(
          id: 'user_${key.hashCode.toRadixString(16)}',
          email: email,
          name: _nameFromEmail(email),
          role: UserRole.traveler,
          createdAt: DateTime.now(),
        );
    _users[key] = profile;
    _current = profile;
    _controller.add(profile);
    return profile;
  }

  @override
  Future<UserProfile> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? phone,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (password.length < 6) {
      throw const FormatException('Password must be at least 6 characters.');
    }
    final key = email.toLowerCase();
    final profile = UserProfile(
      id: 'user_${key.hashCode.toRadixString(16)}',
      email: email,
      name: name,
      role: role,
      phone: phone,
      createdAt: DateTime.now(),
    );
    _users[key] = profile;
    _current = profile;
    _controller.add(profile);
    return profile;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  String _nameFromEmail(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return 'Traveler';
    final raw = email.substring(0, at).replaceAll(RegExp(r'[._-]+'), ' ');
    return raw
        .split(' ')
        .where((p) => p.isNotEmpty)
        .map((p) => p[0].toUpperCase() + p.substring(1))
        .join(' ');
  }
}
