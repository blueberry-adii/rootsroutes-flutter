import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/safe_parse.dart';
import '../models/safety.dart';
import '../models/safety_risk.dart';

/// Server-side safety writes (SOS, trusted contacts, push tokens).
///
/// Write methods return status booleans / nullable payloads rather than
/// throwing, so the calling UI can decide whether to surface a snack or
/// a full retry state. Read methods (like [assess]) return null on
/// unrecoverable errors.
class SafetyApiRepository {
  final ApiClient _api;

  const SafetyApiRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  /// POST /safety/sos.
  Future<String?> postSos({
    required double latitude,
    required double longitude,
    String? tripId,
  }) async {
    try {
      final data = await _api.post('/safety/sos', body: {
        'latitude': latitude,
        'longitude': longitude,
        'tripId': ?tripId,
      });
      final map = data as Map<String, dynamic>?;
      return map?['id'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// POST /users/me/trusted-contacts.
  Future<TrustedContactRecord?> addTrustedContact({
    required String name,
    required String phone,
    required String relation,
  }) async {
    try {
      final data = await _api.post('/users/me/trusted-contacts', body: {
        'name': name,
        'phone': phone,
        'relation': relation,
      });
      final map = data as Map<String, dynamic>?;
      if (map == null) return null;
      return TrustedContactRecord(
        id: map['id'] as String? ?? '',
        contact: TrustedContact(
          name: map['name'] as String? ?? name,
          phone: map['phone'] as String? ?? phone,
          relation: map['relation'] as String? ?? relation,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// GET /users/me/trusted-contacts.
  Future<List<TrustedContactRecord>> listTrustedContacts() async {
    try {
      final r = await _api.getList('/users/me/trusted-contacts');
      return safeParseList<TrustedContactRecord>(
        r.data,
        (m) => TrustedContactRecord(
          id: (m['id'] as String?) ?? '',
          contact: TrustedContact(
            name: (m['name'] as String?) ?? '',
            phone: (m['phone'] as String?) ?? '',
            relation: (m['relation'] as String?) ?? '',
          ),
        ),
        tag: 'trusted_contacts',
      );
    } catch (_) {
      return const [];
    }
  }

  /// POST /safety/check — risk assessment at a coordinate. Null on failure.
  Future<SafetyRiskIndicator?> assess({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final data = await _api.post('/safety/check', body: {
        'latitude': latitude,
        'longitude': longitude,
      });
      final map = data as Map<String, dynamic>?;
      if (map == null) return null;
      final level = switch ((map['riskLevel'] as String?)?.toUpperCase()) {
        'CRITICAL' => SafetyRiskLevel.critical,
        'HIGH' => SafetyRiskLevel.high,
        'MEDIUM' => SafetyRiskLevel.medium,
        _ => SafetyRiskLevel.low,
      };
      final rawReasons = map['reasons'];
      final reasons = rawReasons is List
          ? rawReasons.whereType<String>().toList()
          : const <String>[];
      final rawZones = map['nearbyZones'];
      final rawPoints = map['nearbyEmergencyPoints'];
      return SafetyRiskIndicator(
        level: level,
        reasons: reasons,
        nearbyZones: safeParseList(
          rawZones is List ? rawZones : const [],
          ApiDtos.parseSafetyZone,
          tag: 'safety_check_zones',
        ),
        nearbyEmergencyPoints: safeParseList(
          rawPoints is List ? rawPoints : const [],
          ApiDtos.parseEmergencyPoint,
          tag: 'safety_check_points',
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// POST /safety/checkin — hourly safety pulse. Server creates a SAFETY
  /// notification with a snapshot of nearby risk + closest help.
  Future<bool> hourlyCheckin({
    required double latitude,
    required double longitude,
  }) async {
    try {
      await _api.post('/safety/checkin', body: {
        'latitude': latitude,
        'longitude': longitude,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// POST /users/me/push-tokens.
  Future<bool> registerPushToken({
    required String token,
    required String platform, // 'ios' | 'android' | 'web'
  }) async {
    try {
      await _api.post('/users/me/push-tokens',
          body: {'token': token, 'platform': platform});
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// Server-issued id + payload for a trusted contact.
class TrustedContactRecord {
  final String id;
  final TrustedContact contact;
  const TrustedContactRecord({required this.id, required this.contact});
}
