import '../models/safety.dart';

class MockSafety {
  MockSafety._();

  static const List<SafetyZone> zones = [
    SafetyZone(
      id: 'zone_north_cliff_edge',
      destinationId: 'dest_varkala',
      name: 'North Cliff Edge',
      reason:
          'Unfenced cliff drop. Avoid standing near the edge, especially at dusk and during monsoon.',
      centerLat: 8.7359,
      centerLng: 76.7053,
      radiusMeters: 80,
      level: SafetyZoneLevel.caution,
    ),
    SafetyZone(
      id: 'zone_papanasam_currents',
      destinationId: 'dest_varkala',
      name: 'Papanasam Rip Currents',
      reason:
          'Strong rip currents at high tide. Swim only in lifeguard-marked areas.',
      centerLat: 8.7325,
      centerLng: 76.7080,
      radiusMeters: 200,
      level: SafetyZoneLevel.caution,
    ),
    SafetyZone(
      id: 'zone_isolated_helipad',
      destinationId: 'dest_varkala',
      name: 'Helipad Back-lanes',
      reason:
          'Isolated after dark with poor street lighting. Prefer the cliff road route.',
      centerLat: 8.7318,
      centerLng: 76.7169,
      radiusMeters: 350,
      level: SafetyZoneLevel.avoid,
    ),
    SafetyZone(
      id: 'zone_kappil_backwater',
      destinationId: 'dest_varkala',
      name: 'Kappil Backwater Mouth',
      reason: 'Where lake meets sea currents are unpredictable. No swimming.',
      centerLat: 8.7830,
      centerLng: 76.6830,
      radiusMeters: 150,
      level: SafetyZoneLevel.caution,
    ),
    SafetyZone(
      id: 'zone_night_beach',
      destinationId: 'dest_varkala',
      name: 'Beach after 9pm',
      reason:
          'Unlit and isolated after 9pm. Travel in a group or prefer cliff cafés.',
      centerLat: 8.7333,
      centerLng: 76.7080,
      radiusMeters: 400,
      level: SafetyZoneLevel.caution,
    ),
  ];

  static const List<EmergencyPoint> points = [
    EmergencyPoint(
      id: 'emg_varkala_taluk',
      destinationId: 'dest_varkala',
      name: 'Varkala Taluk Hospital',
      category: 'hospital',
      phone: '+91-470-260-2337',
      lat: 8.7349,
      lng: 76.7207,
    ),
    EmergencyPoint(
      id: 'emg_varkala_police',
      destinationId: 'dest_varkala',
      name: 'Varkala Police Station',
      category: 'police',
      phone: '+91-470-260-2226',
      lat: 8.7364,
      lng: 76.7191,
    ),
    EmergencyPoint(
      id: 'emg_tourism_helpline',
      destinationId: 'dest_varkala',
      name: 'Kerala Tourism 24x7 Helpline',
      category: 'helpline',
      phone: '1364',
      lat: 8.7333,
      lng: 76.7167,
    ),
    EmergencyPoint(
      id: 'emg_lifeguard_papanasam',
      destinationId: 'dest_varkala',
      name: 'Papanasam Lifeguard Post',
      category: 'helpline',
      phone: '+91-470-260-1010',
      lat: 8.7328,
      lng: 76.7091,
    ),
    EmergencyPoint(
      id: 'emg_national_emergency',
      destinationId: 'dest_varkala',
      name: 'National Emergency Number',
      category: 'helpline',
      phone: '112',
      lat: 0,
      lng: 0,
    ),
  ];
}
