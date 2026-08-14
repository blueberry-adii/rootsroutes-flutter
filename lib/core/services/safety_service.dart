import '../../data/models/safety.dart';

/// Provides safety zones, emergency points and geofencing checks.
///
/// The demo uses static demo geofences from mock data. Do not present these
/// as guarantees of safety. Use "safety-aware" language, not "100% safe".
abstract class SafetyService {
  Future<List<SafetyZone>> zonesFor(String destinationId);
  Future<List<EmergencyPoint>> emergencyPointsFor(String destinationId);

  /// Returns a zone if the given [lat],[lng] falls inside its radius.
  Future<SafetyZone?> checkGeofence({
    required String destinationId,
    required double lat,
    required double lng,
  });
}
