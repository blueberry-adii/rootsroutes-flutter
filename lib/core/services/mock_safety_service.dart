import 'dart:math' as math;

import '../../data/mock/mock_safety.dart';
import '../../data/models/safety.dart';
import 'safety_service.dart';

class MockSafetyService implements SafetyService {
  @override
  Future<List<SafetyZone>> zonesFor(String destinationId) async {
    return MockSafety.zones
        .where((z) => z.destinationId == destinationId)
        .toList();
  }

  @override
  Future<List<EmergencyPoint>> emergencyPointsFor(String destinationId) async {
    return MockSafety.points
        .where((p) =>
            p.destinationId == destinationId ||
            p.name.toLowerCase().contains('national'))
        .toList();
  }

  @override
  Future<SafetyZone?> checkGeofence({
    required String destinationId,
    required double lat,
    required double lng,
  }) async {
    for (final z in MockSafety.zones) {
      if (z.destinationId != destinationId) continue;
      final d = _haversineMeters(z.centerLat, z.centerLng, lat, lng);
      if (d <= z.radiusMeters) return z;
    }
    return null;
  }

  double _haversineMeters(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371000.0;
    final dLat = _deg(lat2 - lat1);
    final dLng = _deg(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_deg(lat1)) *
            math.cos(_deg(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  double _deg(double x) => x * math.pi / 180;
}
