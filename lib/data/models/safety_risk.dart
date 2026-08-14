import 'itinerary.dart';
import 'safety.dart';

/// Level of risk assessed for a location by `POST /safety/check`.
/// Maps to the existing [SafetyIndicator] used by SafetyPill.
enum SafetyRiskLevel { low, medium, high, critical }

extension SafetyRiskLevelExt on SafetyRiskLevel {
  /// Bridge into the existing UI enum.
  SafetyIndicator toIndicator() => switch (this) {
        SafetyRiskLevel.low => SafetyIndicator.high, // low risk = high safety
        SafetyRiskLevel.medium => SafetyIndicator.moderate,
        SafetyRiskLevel.high => SafetyIndicator.caution,
        SafetyRiskLevel.critical => SafetyIndicator.caution,
      };

  String get label => switch (this) {
        SafetyRiskLevel.low => 'Low',
        SafetyRiskLevel.medium => 'Medium',
        SafetyRiskLevel.high => 'High',
        SafetyRiskLevel.critical => 'Critical',
      };
}

/// Composite response of `POST /safety/check` — a risk indicator plus the
/// zones / points that fed into it.
class SafetyRiskIndicator {
  final SafetyRiskLevel level;
  final List<String> reasons;
  final List<SafetyZone> nearbyZones;
  final List<EmergencyPoint> nearbyEmergencyPoints;

  const SafetyRiskIndicator({
    required this.level,
    required this.reasons,
    required this.nearbyZones,
    required this.nearbyEmergencyPoints,
  });
}
