import '../../data/models/user_profile.dart';

/// Abstract auth service. Backed by the Node backend's `/auth/*` endpoints
/// via [HttpAuthService] when the backend is reachable, and by an in-memory
/// [MockAuthService] otherwise.
abstract class AuthService {
  Stream<UserProfile?> authStateChanges();
  UserProfile? get currentUser;

  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  });

  Future<UserProfile> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? phone,
  });

  Future<void> signOut();
}
