import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/api_availability.dart';
import '../../data/api/api_client.dart';
import '../../data/api/token_storage.dart';
import '../../data/models/tourist_preferences.dart';
import '../../data/models/trip.dart';
import '../../data/models/user_profile.dart';
import '../../data/repositories/destinations_repository.dart';
import '../../data/repositories/guides_repository.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../data/repositories/preferences_repository.dart';
import '../../data/repositories/safety_api_repository.dart';
import '../../data/repositories/safety_repository.dart';
import '../../data/repositories/saved_places_repository.dart';
import '../../data/repositories/trip_repository.dart';
import '../../data/repositories/trips_api_repository.dart';
import 'ai_trip_planner_service.dart';
import 'auth_service.dart';
import 'guide_matching_service.dart';
import 'http_ai_trip_planner_service.dart';
import 'http_auth_service.dart';
import 'http_route_service.dart';
import 'mock_ai_trip_planner_service.dart';
import 'mock_auth_service.dart';
import 'mock_guide_matching_service.dart';
import 'mock_route_service.dart';
import 'mock_safety_service.dart';
import 'route_service.dart';
import 'safety_service.dart';

// ---------- Infra: API client, tokens, availability ------------------------

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(tokens: ref.watch(tokenStorageProvider)),
);

/// Holds the current live/offline/forcedMock state. Written to by the splash
/// screen after it probes `/health`, read from everywhere else.
class ApiAvailabilityController extends StateNotifier<ApiMode> {
  final ApiAvailability _probe;
  ApiAvailabilityController(this._probe) : super(_probe.mode);

  Future<void> refresh() async {
    state = await _probe.probe();
  }

  void markOffline() {
    _probe.markOffline();
    state = _probe.mode;
  }
}

final apiAvailabilityProvider =
    Provider<ApiAvailability>((ref) => ApiAvailability());

final apiModeProvider =
    StateNotifierProvider<ApiAvailabilityController, ApiMode>((ref) {
  return ApiAvailabilityController(ref.watch(apiAvailabilityProvider));
});

/// Convenience: true when we should hit the real backend.
final apiLiveProvider = Provider<bool>((ref) {
  return ref.watch(apiModeProvider) == ApiMode.live;
});

// ---------- Service providers -----------------------------------------------

/// Auth swaps between mock and HTTP based on availability.
///
/// The AuthService interface is identical either way, so consuming code
/// never has to branch.
final authServiceProvider = Provider<AuthService>((ref) {
  if (ref.watch(apiLiveProvider)) {
    return HttpAuthService(
      ref.watch(apiClientProvider),
      ref.watch(tokenStorageProvider),
    );
  }
  return MockAuthService();
});

/// AI trip planner. Live → hits `/ai/generate-itinerary` on the Node proxy;
/// offline → deterministic mock. Both return the same [GeneratedItinerary]
/// shape so UI code doesn't branch.
final aiTripPlannerProvider = Provider<AiTripPlannerService>((ref) {
  if (ref.watch(apiLiveProvider)) {
    return HttpAiTripPlannerService(ref.watch(apiClientProvider));
  }
  return MockAiTripPlannerService();
});

final guideMatchingProvider =
    Provider<GuideMatchingService>((ref) => MockGuideMatchingService());

/// Route service. `RouteService.fetchRoutes` (pre-trip) still uses the mock
/// because the backend endpoint is trip-scoped. Once a trip is persisted
/// we can call [HttpRouteService.rankForTrip] directly.
final routeServiceProvider = Provider<RouteService>((ref) {
  if (ref.watch(apiLiveProvider)) {
    return HttpRouteService(ref.watch(apiClientProvider));
  }
  return MockRouteService();
});

/// Direct access to the HTTP route service for the trip-scoped ranking call.
final httpRouteServiceProvider = Provider<HttpRouteService?>((ref) {
  if (!ref.watch(apiLiveProvider)) return null;
  return HttpRouteService(ref.watch(apiClientProvider));
});

final safetyServiceProvider =
    Provider<SafetyService>((ref) => MockSafetyService());

/// Backend writes for safety (SOS, trusted contacts, push tokens).
final safetyApiRepoProvider = Provider<SafetyApiRepository>((ref) {
  final live = ref.watch(apiLiveProvider);
  return SafetyApiRepository(
    api: live ? ref.watch(apiClientProvider) : null,
    live: live,
  );
});

final tripRepositoryProvider =
    Provider<TripRepository>((ref) => TripRepository());

// ---------- HTTP-backed repositories with mock fallback ---------------------

final destinationsRepoProvider = Provider<DestinationsRepository>((ref) {
  final live = ref.watch(apiLiveProvider);
  return DestinationsRepository(
    api: live ? ref.watch(apiClientProvider) : null,
    live: live,
  );
});

final guidesRepoProvider = Provider<GuidesRepository>((ref) {
  final live = ref.watch(apiLiveProvider);
  return GuidesRepository(
    api: live ? ref.watch(apiClientProvider) : null,
    live: live,
  );
});

final safetyRepoProvider = Provider<SafetyRepository>((ref) {
  final live = ref.watch(apiLiveProvider);
  return SafetyRepository(
    api: live ? ref.watch(apiClientProvider) : null,
    live: live,
  );
});

final tripsApiRepoProvider = Provider<TripsApiRepository>((ref) {
  final live = ref.watch(apiLiveProvider);
  return TripsApiRepository(
    api: live ? ref.watch(apiClientProvider) : null,
    live: live,
  );
});

final preferencesRepoProvider = Provider<PreferencesRepository>((ref) {
  final live = ref.watch(apiLiveProvider);
  return PreferencesRepository(
    api: live ? ref.watch(apiClientProvider) : null,
    live: live,
  );
});

final savedPlacesRepoProvider = Provider<SavedPlacesRepository>((ref) {
  final live = ref.watch(apiLiveProvider);
  return SavedPlacesRepository(
    api: live ? ref.watch(apiClientProvider) : null,
    live: live,
  );
});

final notificationsRepoProvider = Provider<NotificationsRepository>((ref) {
  final live = ref.watch(apiLiveProvider);
  return NotificationsRepository(
    api: live ? ref.watch(apiClientProvider) : null,
    live: live,
  );
});

// ---------- Auth state ------------------------------------------------------

final authStateProvider = StreamProvider<UserProfile?>((ref) {
  final service = ref.watch(authServiceProvider);
  return service.authStateChanges();
});

final currentUserProvider = Provider<UserProfile?>((ref) {
  return ref.watch(authStateProvider).maybeWhen(
        data: (u) => u,
        orElse: () => ref.watch(authServiceProvider).currentUser,
      );
});

// ---------- Tourist preferences (local mirror of backend) -------------------
//
// State is in-memory but persisted to the backend via [PreferencesRepository]
// whenever it changes (best-effort; no-op when offline). The `HydrationService`
// hydrates it at cold-start.

class TouristPreferencesController extends StateNotifier<TouristPreferences> {
  final Ref _ref;
  TouristPreferencesController(this._ref) : super(const TouristPreferences());

  void setStyle(TravelStyle v) {
    state = state.copyWith(travelStyle: v);
    _persist();
  }

  void setInterests(List<String> v) {
    state = state.copyWith(interests: v);
    _persist();
  }

  void setBudgetTier(BudgetTier v) {
    state = state.copyWith(budgetTier: v);
    _persist();
  }

  void setCustomBudget(int? v) {
    state = state.copyWith(customBudget: v);
    _persist();
  }

  void setTransport(TransportPref v) {
    state = state.copyWith(transportPref: v);
    _persist();
  }

  void setSafety(SafetyPreferences v) {
    state = state.copyWith(safety: v);
    _persist();
  }

  /// Called by the hydration service after fetching the server copy.
  /// Skips the write-back to avoid a redundant PUT.
  void replaceAll(TouristPreferences prefs) {
    state = prefs;
  }

  void _persist() {
    // Fire and forget — offline mode is a no-op inside the repo.
    _ref.read(preferencesRepoProvider).save(state);
  }
}

final touristPreferencesProvider =
    StateNotifierProvider<TouristPreferencesController, TouristPreferences>(
        (ref) => TouristPreferencesController(ref));

// ---------- Trip state ------------------------------------------------------

final activeTripProvider = StateProvider<Trip?>((ref) => null);
final tripsProvider = StateProvider<List<Trip>>((ref) => const []);
