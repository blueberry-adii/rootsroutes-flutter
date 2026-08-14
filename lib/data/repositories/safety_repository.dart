import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/safe_parse.dart';
import '../mock/mock_safety.dart';
import '../models/safety.dart';

/// Reads safety zones + emergency points. Both fall back to the mock corpus
/// on any failure — network, malformed JSON, wrong-type field, missing id.
class SafetyRepository {
  final ApiClient? api;
  final bool live;

  const SafetyRepository({this.api, this.live = false});

  Future<List<SafetyZone>> zones(
      {String destinationId = 'dest_varkala'}) async {
    final api = this.api;
    if (!live || api == null) {
      return MockSafety.zones
          .where((z) => z.destinationId == destinationId)
          .toList();
    }
    try {
      final r = await api.getList('/safety/zones');
      final parsed = safeParseList(r.data, ApiDtos.parseSafetyZone,
          tag: 'safety_zones');
      return parsed.isEmpty
          ? MockSafety.zones
              .where((z) => z.destinationId == destinationId)
              .toList()
          : parsed;
    } catch (_) {
      return MockSafety.zones
          .where((z) => z.destinationId == destinationId)
          .toList();
    }
  }

  Future<List<EmergencyPoint>> emergencyPoints({
    String destinationId = 'dest_varkala',
  }) async {
    final api = this.api;
    if (!live || api == null) {
      return MockSafety.points
          .where((p) =>
              p.destinationId == destinationId ||
              p.name.toLowerCase().contains('national'))
          .toList();
    }
    try {
      final r = await api.getList('/safety/emergency-points');
      final parsed = safeParseList(r.data, ApiDtos.parseEmergencyPoint,
          tag: 'emergency_points');
      return parsed.isEmpty ? MockSafety.points.toList() : parsed;
    } catch (_) {
      return MockSafety.points.toList();
    }
  }

  Future<({List<EmergencyPoint> emergency, List<SafetyZone> zones})>
      nearby({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) async {
    final api = this.api;
    if (!live || api == null) {
      return (
        emergency: MockSafety.points.toList(),
        zones: MockSafety.zones.toList(),
      );
    }
    try {
      final data = await api.getData('/safety/nearby', query: {
        'latitude': lat.toString(),
        'longitude': lng.toString(),
        'radiusKm': radiusKm.toString(),
      });
      final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
      final emergency = safeParseList(
          _asList(map['emergencyPoints']), ApiDtos.parseEmergencyPoint);
      final zones = safeParseList(
          _asList(map['safetyZones']), ApiDtos.parseSafetyZone);
      return (emergency: emergency, zones: zones);
    } catch (_) {
      return (
        emergency: MockSafety.points.toList(),
        zones: MockSafety.zones.toList(),
      );
    }
  }

  List<dynamic> _asList(Object? v) {
    if (v is List) return v;
    if (v is String && v.trim().isNotEmpty) {
      return v.split(RegExp(r'[\n;,]+')).map((s) => s.trim()).toList();
    }
    return const [];
  }
}
