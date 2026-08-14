import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Abstraction over a real push provider (FCM / APNs / web push).
///
/// We ship the [NoopPushNotificationService] by default — nothing is faked,
/// no fake token is ever sent to the backend. Once Firebase Messaging is
/// configured, drop in a `FirebasePushNotificationService` implementation
/// that calls `register(token, platform)` when the SDK yields a real token,
/// and the existing `POST /users/me/push-tokens` wiring takes over.
abstract class PushNotificationService {
  /// Called at app startup + on refreshed permission grants. Implementations
  /// should request permission, retrieve a token, and call [register] when
  /// they have one. No-op is a legitimate implementation.
  Future<void> initialize();

  /// Register a real, provider-issued token with the backend.
  Future<bool> register({required String token, required String platform});
}

class NoopPushNotificationService implements PushNotificationService {
  final Ref _ref;
  NoopPushNotificationService(this._ref);

  @override
  Future<void> initialize() async {
    // No push provider is bundled. Real implementations should:
    //   1. request notification permission,
    //   2. subscribe to token refresh,
    //   3. call `register(...)` when a token is available.
  }

  @override
  Future<bool> register({required String token, required String platform}) {
    // Genuine tokens flow through the existing safety-api repo which the
    // backend already accepts. We deliberately don't invent one.
    return _ref.read(safetyApiRepoProvider).registerPushToken(
          token: token,
          platform: platform,
        );
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>(
  (ref) => NoopPushNotificationService(ref),
);
