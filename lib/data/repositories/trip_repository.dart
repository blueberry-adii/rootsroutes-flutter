import '../models/trip.dart';

/// Simple in-memory repository for trips.
///
/// The backend copy is written via [TripsApiRepository] when live; this local
/// cache is what the UI reads for instant rendering + offline demo mode.
class TripRepository {
  final List<Trip> _trips = [];

  Future<List<Trip>> list() async => List.unmodifiable(_trips);

  Future<void> add(Trip trip) async {
    _trips.add(trip);
  }

  Future<void> update(Trip trip) async {
    final idx = _trips.indexWhere((t) => t.id == trip.id);
    if (idx >= 0) _trips[idx] = trip;
  }

  Future<Trip?> byId(String id) async {
    try {
      return _trips.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> remove(String id) async {
    _trips.removeWhere((t) => t.id == id);
  }
}
