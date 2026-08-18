import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/api_availability.dart';
import '../../data/api/api_client.dart';
import '../../data/api/token_storage.dart';
import '../../data/models/tourist_preferences.dart';
import '../../data/models/trip.dart';
import '../../data/models/user_profile.dart';
import '../../data/repositories/destinations_repository.dart';
import '../../data/repositories/blogs_repository.dart';
import '../../data/repositories/experiences_repository.dart';
import '../../data/repositories/guides_repository.dart';
import '../../data/repositories/messages_repository.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../data/repositories/stays_repository.dart';
import '../../data/repositories/preferences_repository.dart';
import '../../data/repositories/safety_api_repository.dart';
import '../../data/repositories/safety_repository.dart';
import '../../data/repositories/saved_places_repository.dart';
import '../../data/repositories/trip_repository.dart';
import '../../data/repositories/trips_api_repository.dart';
import 'ai_trip_planner_service.dart';
import 'auth_service.dart';
import 'http_ai_trip_planner_service.dart';
import 'http_auth_service.dart';
import 'http_route_service.dart';

// ---------- Infra: API client, tokens, connectivity --------------------------

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(tokens: ref.watch(tokenStorageProvider)),
);

/// Connectivity indicator — the app is now backend-only, so this is purely
/// informational (used by the top-bar mode banner). Repos never branch on it;
/// they always call the backend and let failures surface as retry UI.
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

/// Kept for the connectivity banner. Do NOT gate repositories on this flag —
/// they call the backend unconditionally and throw on failure.
final apiLiveProvider = Provider<bool>((ref) {
  return ref.watch(apiModeProvider) == ApiMode.live;
});

// ---------- Service providers (always HTTP) ---------------------------------

final authServiceProvider = Provider<AuthService>((ref) {
  return HttpAuthService(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
  );
});

final aiTripPlannerProvider = Provider<AiTripPlannerService>((ref) {
  return HttpAiTripPlannerService(ref.watch(apiClientProvider));
});

/// Trip-scoped route ranking. Always available now that we're HTTP-only.
final httpRouteServiceProvider = Provider<HttpRouteService>((ref) {
  return HttpRouteService(ref.watch(apiClientProvider));
});

final safetyApiRepoProvider = Provider<SafetyApiRepository>((ref) {
  return SafetyApiRepository(api: ref.watch(apiClientProvider));
});

final tripRepositoryProvider =
    Provider<TripRepository>((ref) => TripRepository());

// ---------- HTTP-backed repositories ----------------------------------------

final destinationsRepoProvider = Provider<DestinationsRepository>((ref) {
  return DestinationsRepository(api: ref.watch(apiClientProvider));
});

final guidesRepoProvider = Provider<GuidesRepository>((ref) {
  return GuidesRepository(api: ref.watch(apiClientProvider));
});

final safetyRepoProvider = Provider<SafetyRepository>((ref) {
  return SafetyRepository(api: ref.watch(apiClientProvider));
});

final tripsApiRepoProvider = Provider<TripsApiRepository>((ref) {
  return TripsApiRepository(api: ref.watch(apiClientProvider));
});

final preferencesRepoProvider = Provider<PreferencesRepository>((ref) {
  return PreferencesRepository(api: ref.watch(apiClientProvider));
});

final savedPlacesRepoProvider = Provider<SavedPlacesRepository>((ref) {
  return SavedPlacesRepository(api: ref.watch(apiClientProvider));
});

final notificationsRepoProvider = Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(api: ref.watch(apiClientProvider));
});

final messagesRepoProvider = Provider<MessagesRepository>((ref) {
  return MessagesRepository(api: ref.watch(apiClientProvider));
});

final experiencesRepoProvider = Provider<ExperiencesRepository>((ref) {
  return ExperiencesRepository(api: ref.watch(apiClientProvider));
});

final staysRepoProvider = Provider<StaysRepository>((ref) {
  return StaysRepository(api: ref.watch(apiClientProvider));
});

final blogsRepoProvider = Provider<BlogsRepository>((ref) {
  return BlogsRepository(api: ref.watch(apiClientProvider));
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
// whenever it changes (best-effort). The `HydrationService` hydrates it at
// cold-start.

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
    // Fire and forget — errors are swallowed inside the repo.
    _ref.read(preferencesRepoProvider).save(state);
  }
}

final touristPreferencesProvider =
    StateNotifierProvider<TouristPreferencesController, TouristPreferences>(
        (ref) => TouristPreferencesController(ref));

// ---------- Trip state ------------------------------------------------------

final activeTripProvider = StateProvider<Trip?>((ref) => null);
final tripsProvider = StateProvider<List<Trip>>((ref) => const []);
