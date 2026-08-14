import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/api_availability.dart';
import '../../data/models/trip.dart';
import 'notifications_controller.dart';
import 'providers.dart';
import 'saved_places_controller.dart';

/// Coordinated cold-start / post-login hydration. Runs after `/auth/me`
/// succeeds and pulls the user's server-side state in parallel so the app
/// opens with real data instead of a session-only shell.
///
/// Safe to call repeatedly — every step short-circuits when the backend
/// isn't live, and providers are the source of truth so a second call
/// simply refreshes them.
class HydrationService {
  final Ref _ref;
  HydrationService(this._ref);

  bool _running = false;
  bool _completedForSession = false;

  bool get completed => _completedForSession;

  Future<void> hydrateAll({bool force = false}) async {
    // Skip when mocks are on (nothing to fetch) or when we're already done.
    if (_running) return;
    if (_completedForSession && !force) return;
    final mode = _ref.read(apiModeProvider);
    if (mode != ApiMode.live) {
      _completedForSession = true;
      return;
    }
    _running = true;
    try {
      // Fire in parallel — none depend on each other.
      await Future.wait([
        _loadPreferences(),
        _loadTrips(),
        _loadSavedPlaces(),
        _loadNotifications(),
      ]);
      _completedForSession = true;
    } finally {
      _running = false;
    }
  }

  /// Wipe the "already hydrated" flag so the next login starts fresh.
  void reset() {
    _completedForSession = false;
  }

  Future<void> _loadPreferences() async {
    final prefs = await _ref.read(preferencesRepoProvider).fetch();
    if (prefs == null) return;
    _ref.read(touristPreferencesProvider.notifier).replaceAll(prefs);
  }

  Future<void> _loadSavedPlaces() async {
    await _ref.read(savedPlacesProvider.notifier).hydrate();
  }

  Future<void> _loadNotifications() async {
    await _ref.read(notificationsProvider.notifier).hydrate();
  }

  Future<void> _loadTrips() async {
    final trips = await _ref.read(tripsApiRepoProvider).listTrips();
    if (trips.isEmpty) return;
    _ref.read(tripsProvider.notifier).state = trips;

    // Surface an active trip if the server marked any as such.
    final active = trips.firstWhere(
      (t) => t.status == TripStatus.active,
      orElse: () =>
          Trip(id: '', userId: '', request: trips.first.request,
              itinerary: trips.first.itinerary,
              status: TripStatus.planned,
              createdAt: DateTime.now()),
    );
    if (active.id.isNotEmpty) {
      _ref.read(activeTripProvider.notifier).state = active;
    }
  }
}

final hydrationServiceProvider =
    Provider<HydrationService>((ref) => HydrationService(ref));
