import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/safe_parse.dart';
import '../models/safety.dart';

/// Backend-only safety repository. Throws on network / server failure so
/// the calling screen can render a retry state.
class SafetyRepository {
  final ApiClient _api;

  const SafetyRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  Future<List<SafetyZone>> zones({String destinationId = 'dest_varkala'}) async {
    final r = await _api.getList('/safety/zones');
    return safeParseList(r.data, ApiDtos.parseSafetyZone, tag: 'safety_zones');
  }

  Future<List<EmergencyPoint>> emergencyPoints({
    String destinationId = 'dest_varkala',
  }) async {
    final r = await _api.getList('/safety/emergency-points');
    return safeParseList(r.data, ApiDtos.parseEmergencyPoint,
        tag: 'emergency_points');
  }

  Future<({List<EmergencyPoint> emergency, List<SafetyZone> zones})> nearby({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) async {
    final data = await _api.getData('/safety/nearby', query: {
      'latitude': lat.toString(),
      'longitude': lng.toString(),
      'radiusKm': radiusKm.toString(),
    });
    final map =
        data is Map<String, dynamic> ? data : const <String, dynamic>{};
    final emergency = safeParseList(
        _asList(map['emergencyPoints']), ApiDtos.parseEmergencyPoint);
    final zones =
        safeParseList(_asList(map['safetyZones']), ApiDtos.parseSafetyZone);
    return (emergency: emergency, zones: zones);
  }

  List<dynamic> _asList(Object? v) {
    if (v is List) return v;
    if (v is String && v.trim().isNotEmpty) {
      return v.split(RegExp(r'[\n;,]+')).map((s) => s.trim()).toList();
    }
    return const [];
  }
}
