import '../api/api_client.dart';
import '../api/api_dtos.dart';
import '../api/safe_parse.dart';
import '../models/safety.dart';
import '../models/safety_risk.dart';

/// Server-side safety writes (SOS, trusted contacts, push tokens).
/// All methods are best-effort: they return status booleans rather than
/// throwing, so the UI can keep working when the backend is down.
class SafetyApiRepository {
  final ApiClient? api;
  final bool live;

  const SafetyApiRepository({this.api, this.live = false});

  /// `POST /safety/sos`. Server persists the event and pings trusted
  /// contacts. Returns the server-issued alert id (or null when offline).
  Future<String?> postSos({
    required double latitude,
    required double longitude,
    String? tripId,
  }) async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.post('/safety/sos', body: {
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

  /// `POST /users/me/trusted-contacts`.
  Future<TrustedContactRecord?> addTrustedContact({
    required String name,
    required String phone,
    required String relation,
  }) async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.post('/users/me/trusted-contacts', body: {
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

  /// `GET /users/me/trusted-contacts`. Backend hasn't formally listed this
  /// but standard REST convention. Falls back to empty when unreachable.
  Future<List<TrustedContactRecord>> listTrustedContacts() async {
    final api = this.api;
    if (!live || api == null) return const [];
    try {
      final r = await api.getList('/users/me/trusted-contacts');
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

  /// `POST /safety/check` — assess risk at a coordinate. Returns null when
  /// offline OR when the endpoint isn't shipped yet (client stays on the
  /// fallback hard-coded indicator in that case; see BACKEND_REQUESTS.md).
  Future<SafetyRiskIndicator?> assess({
    required double latitude,
    required double longitude,
  }) async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.post('/safety/check', body: {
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

  /// `POST /safety/checkin` — hourly safety pulse. Server creates a SAFETY
  /// notification with a snapshot of nearby risk + closest help. Returns
  /// true on success.
  Future<bool> hourlyCheckin({
    required double latitude,
    required double longitude,
  }) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.post('/safety/checkin', body: {
        'latitude': latitude,
        'longitude': longitude,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// `POST /users/me/push-tokens` — registers an FCM/APNs token so the
  /// backend can push notifications to this device.
  Future<bool> registerPushToken({
    required String token,
    required String platform, // 'ios' | 'android' | 'web'
  }) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.post('/users/me/push-tokens',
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
