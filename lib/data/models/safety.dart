enum SafetyZoneLevel { info, caution, avoid }

class SafetyZone {
  final String id;
  final String destinationId;
  final String name;
  final String reason;
  final double centerLat;
  final double centerLng;
  final double radiusMeters;
  final SafetyZoneLevel level;

  const SafetyZone({
    required this.id,
    required this.destinationId,
    required this.name,
    required this.reason,
    required this.centerLat,
    required this.centerLng,
    required this.radiusMeters,
    required this.level,
  });
}

class EmergencyPoint {
  final String id;
  final String destinationId;
  final String name;
  final String category; // hospital, police, helpline
  final String phone;
  final double lat;
  final double lng;

  const EmergencyPoint({
    required this.id,
    required this.destinationId,
    required this.name,
    required this.category,
    required this.phone,
    required this.lat,
    required this.lng,
  });
}

class TrustedContact {
  final String name;
  final String phone;
  final String relation;

  const TrustedContact({
    required this.name,
    required this.phone,
    required this.relation,
  });
}
