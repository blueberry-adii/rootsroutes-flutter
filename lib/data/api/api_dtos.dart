import '../models/accommodation.dart';
import '../models/destination.dart';
import '../models/experience.dart';
import '../models/guide.dart';
import '../models/itinerary.dart';
import '../models/safety.dart';
import '../models/tourist_preferences.dart';
import '../models/user_profile.dart';

/// Parsers that translate the Node backend's JSON shape into the app's
/// existing domain models. Keep the app model API stable; adapt at the seam.
///
/// **All parsers are crash-proof by design**: they never use bare `as T`
/// casts. Every field goes through a defensive helper that tolerates:
///   * missing fields (returns fallback)
///   * type shifts (int ↔ double ↔ String ↔ bool)
///   * `null` values
///   * lists arriving as delimited strings
///
/// A malformed row will therefore produce a slightly-empty domain object
/// instead of throwing. Callers still get to log / skip via a per-item
/// try/catch at the repo layer.
class ApiDtos {
  ApiDtos._();

  // --------------------------------------------------------------------
  // Auth / user
  // --------------------------------------------------------------------
  static UserProfile parseUser(Map<String, dynamic> m) {
    return UserProfile(
      id: _asString(m['id']),
      email: _asString(m['email']),
      name: _asString(m['name'], fallback: 'Traveler'),
      role: _roleFromBackend(_asStringOrNull(m['role'])),
      avatarUrl: _asStringOrNull(m['profileImage']),
      phone: _asStringOrNull(m['phone']),
      createdAt: _asDate(m['createdAt']) ?? DateTime.now(),
    );
  }

  static UserRole _roleFromBackend(String? role) {
    switch (role) {
      case 'GUIDE':
        return UserRole.guide;
      case 'ADMIN':
        return UserRole.admin;
      case 'TOURIST':
      default:
        return UserRole.traveler;
    }
  }

  static String userRoleToBackend(UserRole role) => switch (role) {
        UserRole.guide => 'GUIDE',
        UserRole.admin => 'ADMIN',
        UserRole.traveler => 'TOURIST',
      };

  // --------------------------------------------------------------------
  // Preferences
  // --------------------------------------------------------------------
  static TouristPreferences parsePreferences(Map<String, dynamic> m) {
    return TouristPreferences(
      travelStyle: _travelStyleFrom(_asStringOrNull(m['travelStyle'])),
      interests:
          _asList(m['interests']).whereType<String>().toList(),
      budgetTier: _budgetTierFrom(_asStringOrNull(m['budgetPreference'])),
      transportPref: _transportFrom(_asStringOrNull(m['preferredTransport'])),
      safety: _safetyFrom(
        m['safetyPreferences'] is Map
            ? (m['safetyPreferences'] as Map).cast<String, dynamic>()
            : null,
        preferWomenExplicit:
            _asStringOrNull(m['preferredGuideGender']) == 'FEMALE',
      ),
    );
  }

  static Map<String, dynamic> preferencesToBackend(TouristPreferences p) => {
        'travelStyle': _travelStyleTo(p.travelStyle),
        'budgetPreference': _budgetTierTo(p.budgetTier),
        'preferredTransport': _transportTo(p.transportPref),
        'interests': p.interests,
        'safetyPreferences': {
          'avoidIsolatedAreas': p.safety.avoidIsolatedLocations,
          'avoidLateNightTravel': p.safety.avoidLateNightTravel,
          'preferVerifiedGuides': p.safety.preferVerifiedGuides,
          'preferWomenGuides': p.safety.preferWomenGuides,
        },
        'preferredGuideGender': p.safety.preferWomenGuides ? 'FEMALE' : 'ANY',
      };

  static TravelStyle _travelStyleFrom(String? s) => switch (s) {
        'COUPLE' => TravelStyle.couple,
        'FAMILY' => TravelStyle.family,
        'FRIENDS' => TravelStyle.friends,
        'GROUP' || 'ADVENTURE' => TravelStyle.group,
        _ => TravelStyle.solo,
      };
  static String _travelStyleTo(TravelStyle s) => switch (s) {
        TravelStyle.solo => 'SOLO',
        TravelStyle.couple => 'COUPLE',
        TravelStyle.family => 'FAMILY',
        TravelStyle.friends => 'FRIENDS',
        TravelStyle.group => 'GROUP',
      };

  static BudgetTier _budgetTierFrom(String? s) => switch (s) {
        'LOW' => BudgetTier.budget,
        'HIGH' => BudgetTier.premium,
        _ => BudgetTier.moderate,
      };
  static String _budgetTierTo(BudgetTier t) => switch (t) {
        BudgetTier.budget => 'LOW',
        BudgetTier.moderate => 'MEDIUM',
        BudgetTier.premium => 'HIGH',
      };

  static TransportPref _transportFrom(String? s) => switch (s) {
        'BUS' => TransportPref.bus,
        'CAR' => TransportPref.car,
        'BIKE' => TransportPref.bike,
        'PUBLIC_TRANSPORT' => TransportPref.publicTransport,
        'WALKING' => TransportPref.walking,
        _ => TransportPref.train,
      };
  static String _transportTo(TransportPref t) => switch (t) {
        TransportPref.train => 'TRAIN',
        TransportPref.bus => 'BUS',
        TransportPref.car => 'CAR',
        TransportPref.bike => 'BIKE',
        TransportPref.publicTransport => 'PUBLIC_TRANSPORT',
        TransportPref.walking => 'WALKING',
      };

  static SafetyPreferences _safetyFrom(
    Map<String, dynamic>? m, {
    required bool preferWomenExplicit,
  }) {
    return SafetyPreferences(
      avoidIsolatedLocations:
          _asBool(m?['avoidIsolatedAreas'], fallback: true),
      avoidLateNightTravel:
          _asBool(m?['avoidLateNightTravel'], fallback: true),
      preferVerifiedGuides:
          _asBool(m?['preferVerifiedGuides'], fallback: true),
      preferWomenGuides:
          _asBool(m?['preferWomenGuides'], fallback: preferWomenExplicit),
    );
  }

  // --------------------------------------------------------------------
  // Destinations
  // --------------------------------------------------------------------
  static Destination parseDestination(Map<String, dynamic> m) {
    final categoryStr = _asString(m['category']);
    final city = _asString(m['city']);
    final state = _asStringOrNull(m['state']);
    return Destination(
      id: _asString(m['id']),
      name: _asString(m['name'], fallback: 'Destination'),
      region: '$city${state != null ? ', $state' : ''}'.trim(),
      tagline: _asString(m['description']).split('.').first,
      description: _asString(m['description']),
      imageUrl: _asString(m['imageUrl']),
      lat: _asDouble(m['latitude']) ?? 0,
      lng: _asDouble(m['longitude']) ?? 0,
      categories: [_titleCase(categoryStr)],
      rating: _asDouble(m['rating']) ?? 4.5,
      rootsScore: _asInt(m['rootsScore'], fallback: 85),
      safetyScore: _asInt(m['safetyScore'], fallback: 85),
    );
  }

  static PlaceOfInterest parsePlace(Map<String, dynamic> m) {
    return PlaceOfInterest(
      id: _asString(m['id']),
      destinationId: _asString(m['destinationId']),
      name: _asString(m['name']),
      category: _asString(m['category'], fallback: 'Place'),
      imageUrl: _asString(m['imageUrl']),
      rating: _asDouble(m['rating']) ?? 4.5,
      visitDuration: Duration(minutes: _asInt(m['durationMinutes'], fallback: 60)),
      bestTime: _asString(m['bestTime'], fallback: 'Anytime'),
      approxCostInr: _asInt(m['price']),
      lat: _asDouble(m['latitude']) ?? 0,
      lng: _asDouble(m['longitude']) ?? 0,
      description: _asString(m['description']),
      safetyScore: _asInt(m['safetyScore'], fallback: 85),
      rootsScore: _asInt(m['rootsScore'], fallback: 85),
    );
  }

  // --------------------------------------------------------------------
  // Experiences
  // --------------------------------------------------------------------
  static LocalExperience parseExperience(Map<String, dynamic> m) {
    return LocalExperience(
      id: _asString(m['id']),
      name: _asString(m['name']),
      category: _asString(m['category'], fallback: 'Experience'),
      provider:
          _asString(m['providerName'], fallback: 'Local provider'),
      imageUrl: _asString(m['imageUrl']),
      duration: Duration(minutes: _asInt(m['durationMinutes'], fallback: 60)),
      priceInr: _asInt(m['price']),
      rating: _asDouble(m['rating']) ?? 4.5,
      rootsScore: _asInt(m['rootsScore'], fallback: 85),
      description: _asString(m['description']),
    );
  }

  // --------------------------------------------------------------------
  // Accommodations
  // --------------------------------------------------------------------
  static Accommodation parseAccommodation(Map<String, dynamic> m) {
    return Accommodation(
      id: _asString(m['id']),
      name: _asString(m['name']),
      type: StayType.homestay,
      imageUrl: _asString(m['imageUrl']),
      location: _asString(m['address']),
      pricePerNightInr: _asInt(m['pricePerNight']),
      rating: _asDouble(m['rating']) ?? 4.5,
      amenities:
          _asList(m['amenities']).whereType<String>().toList(),
      isVerified: _asBool(m['isVerified']),
      isCommunity: false,
      description: _asString(m['description']),
    );
  }

  // --------------------------------------------------------------------
  // Guides
  // --------------------------------------------------------------------
  static LocalGuide parseGuide(Map<String, dynamic> m) {
    final user = m['user'] is Map
        ? (m['user'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    return LocalGuide(
      id: _asString(m['id']),
      userId: _asString(user['id']),
      name: _asString(user['name'], fallback: 'Guide'),
      location: _asString(m['location']),
      bio: _asString(m['bio']),
      photoUrl: _asString(user['profileImage']),
      languages: _asList(m['languages']).whereType<String>().toList(),
      expertise:
          _asList(m['specializations']).whereType<String>().toList(),
      yearsExperience: _asInt(m['experienceYears']),
      pricePerDayInr: _asInt(m['pricePerDay']),
      rating: _asDouble(m['rating']) ?? 4.5,
      reviewsCount: _asInt(m['reviewCount']),
      isVerified: _asBool(user['isVerified']),
      isWoman: _asStringOrNull(user['gender']) == 'FEMALE',
      availableForDemoDates: _asBool(m['isAvailable'], fallback: true),
      isDemo: false,
    );
  }

  static GuideMatch parseGuideMatch(Map<String, dynamic> m) {
    final meta = m['recommendationMeta'] is Map
        ? (m['recommendationMeta'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final reasons =
        _asList(meta['reasons']).whereType<String>().toList();
    return GuideMatch(
      guide: parseGuide(m),
      matchPercent: _asInt(meta['score'], fallback: 80),
      reasons: reasons.isNotEmpty ? reasons : const ['Recommended for you'],
    );
  }

  // --------------------------------------------------------------------
  // Safety
  // --------------------------------------------------------------------
  static SafetyZone parseSafetyZone(Map<String, dynamic> m) {
    final level = _asString(m['riskLevel'], fallback: 'MEDIUM').toUpperCase();
    return SafetyZone(
      id: _asString(m['id']),
      destinationId: _asString(m['destinationId']),
      name: _asString(m['name']),
      reason: _asString(m['description']),
      centerLat: _asDouble(m['latitude']) ?? 0,
      centerLng: _asDouble(m['longitude']) ?? 0,
      radiusMeters: _asDouble(m['radius']) ?? 100,
      level: switch (level) {
        'HIGH' || 'CRITICAL' => SafetyZoneLevel.avoid,
        'MEDIUM' => SafetyZoneLevel.caution,
        _ => SafetyZoneLevel.info,
      },
    );
  }

  static EmergencyPoint parseEmergencyPoint(Map<String, dynamic> m) {
    final type = _asString(m['type']).toLowerCase();
    return EmergencyPoint(
      id: _asString(m['id']),
      destinationId: _asString(m['destinationId']),
      name: _asString(m['name']),
      category: type.isEmpty ? 'helpline' : type,
      phone: _asString(m['phone']),
      lat: _asDouble(m['latitude']) ?? 0,
      lng: _asDouble(m['longitude']) ?? 0,
    );
  }

  // --------------------------------------------------------------------
  // Trips / itinerary
  // --------------------------------------------------------------------
  static ItineraryActivity parseItineraryItem(
    Map<String, dynamic> m,
    DateTime dayDate,
  ) {
    final startTime = _asString(m['startTime'], fallback: '09:00');
    final parts = startTime.split(':');
    final h = int.tryParse(parts.first) ?? 9;
    final min = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final at = DateTime(dayDate.year, dayDate.month, dayDate.day, h, min);
    return ItineraryActivity(
      id: _asString(m['id']),
      kind: ActivityKind.experience,
      title: _asString(m['title']),
      subtitle: _asString(m['description']),
      time: at,
      duration: Duration(minutes: _asInt(m['durationMinutes'], fallback: 60)),
      approxCostInr: _asInt(m['estimatedCost']),
      locationName: null,
      lat: _asDouble(m['latitude']),
      lng: _asDouble(m['longitude']),
      safety: SafetyIndicator.high,
      placeId: _asStringOrNull(m['destinationId']),
      visited: _asStringOrNull(m['status']) == 'VISITED',
    );
  }

  // --------------------------------------------------------------------
  // Defensive helpers
  // --------------------------------------------------------------------

  /// Never throws. Returns [fallback] when the value is null or missing.
  /// Coerces int/double/bool via toString.
  static String _asString(Object? v, {String fallback = ''}) {
    if (v == null) return fallback;
    if (v is String) return v;
    return v.toString();
  }

  /// Preserves null.
  static String? _asStringOrNull(Object? v) {
    if (v == null) return null;
    if (v is String) return v.isEmpty ? null : v;
    return v.toString();
  }

  static int _asInt(Object? v, {int fallback = 0}) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is bool) return v ? 1 : 0;
    if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.toInt() ?? fallback;
    return fallback;
  }

  static double? _asDouble(Object? v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is bool) return v ? 1.0 : 0.0;
    return double.tryParse(v.toString());
  }

  static bool _asBool(Object? v, {bool fallback = false}) {
    if (v == null) return fallback;
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final lower = v.toLowerCase();
      if (lower == 'true' || lower == 'yes' || lower == '1') return true;
      if (lower == 'false' || lower == 'no' || lower == '0') return false;
    }
    return fallback;
  }

  static DateTime? _asDate(Object? v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  /// Coerces to List, tolerating a backend that serialises `,`/`;`/newline
  /// delimited strings for what should be arrays.
  static List<dynamic> _asList(Object? v) {
    if (v is List) return v;
    if (v is String) {
      if (v.trim().isEmpty) return const [];
      return v
          .split(RegExp(r'[\n;,]+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return const [];
  }

  static String _titleCase(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }
}
