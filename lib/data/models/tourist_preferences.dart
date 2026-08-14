enum TravelStyle { solo, couple, family, friends, group }
enum BudgetTier { budget, moderate, premium }
enum TransportPref { train, bus, car, bike, publicTransport, walking }

const List<String> kAllInterests = [
  'Beaches',
  'Nature',
  'Food',
  'Culture',
  'History',
  'Adventure',
  'Photography',
  'Spirituality',
  'Shopping',
  'Nightlife',
  'Hidden places',
  'Local experiences',
];

class SafetyPreferences {
  final bool avoidIsolatedLocations;
  final bool avoidLateNightTravel;
  final bool preferVerifiedGuides;
  final bool preferWomenGuides;
  final bool preferPopulatedRoutes;
  final bool shareTripWithContact;

  const SafetyPreferences({
    this.avoidIsolatedLocations = true,
    this.avoidLateNightTravel = true,
    this.preferVerifiedGuides = true,
    this.preferWomenGuides = false,
    this.preferPopulatedRoutes = true,
    this.shareTripWithContact = false,
  });

  SafetyPreferences copyWith({
    bool? avoidIsolatedLocations,
    bool? avoidLateNightTravel,
    bool? preferVerifiedGuides,
    bool? preferWomenGuides,
    bool? preferPopulatedRoutes,
    bool? shareTripWithContact,
  }) =>
      SafetyPreferences(
        avoidIsolatedLocations:
            avoidIsolatedLocations ?? this.avoidIsolatedLocations,
        avoidLateNightTravel: avoidLateNightTravel ?? this.avoidLateNightTravel,
        preferVerifiedGuides: preferVerifiedGuides ?? this.preferVerifiedGuides,
        preferWomenGuides: preferWomenGuides ?? this.preferWomenGuides,
        preferPopulatedRoutes:
            preferPopulatedRoutes ?? this.preferPopulatedRoutes,
        shareTripWithContact:
            shareTripWithContact ?? this.shareTripWithContact,
      );

  Map<String, dynamic> toMap() => {
        'avoid_isolated_places': avoidIsolatedLocations,
        'avoid_late_night': avoidLateNightTravel,
        'prefer_verified_guides': preferVerifiedGuides,
        'prefer_women_guides': preferWomenGuides,
        'prefer_populated_routes': preferPopulatedRoutes,
        'share_trip_with_contact': shareTripWithContact,
      };

  factory SafetyPreferences.fromMap(Map<String, dynamic> m) =>
      SafetyPreferences(
        avoidIsolatedLocations: m['avoid_isolated_places'] as bool? ?? true,
        avoidLateNightTravel: m['avoid_late_night'] as bool? ?? true,
        preferVerifiedGuides: m['prefer_verified_guides'] as bool? ?? true,
        preferWomenGuides: m['prefer_women_guides'] as bool? ?? false,
        preferPopulatedRoutes: m['prefer_populated_routes'] as bool? ?? true,
        shareTripWithContact: m['share_trip_with_contact'] as bool? ?? false,
      );
}

class TouristPreferences {
  final TravelStyle travelStyle;
  final List<String> interests;
  final BudgetTier budgetTier;
  final int? customBudget;
  final TransportPref transportPref;
  final SafetyPreferences safety;

  const TouristPreferences({
    this.travelStyle = TravelStyle.solo,
    this.interests = const ['Beaches', 'Food', 'Culture'],
    this.budgetTier = BudgetTier.moderate,
    this.customBudget,
    this.transportPref = TransportPref.train,
    this.safety = const SafetyPreferences(),
  });

  TouristPreferences copyWith({
    TravelStyle? travelStyle,
    List<String>? interests,
    BudgetTier? budgetTier,
    int? customBudget,
    TransportPref? transportPref,
    SafetyPreferences? safety,
  }) =>
      TouristPreferences(
        travelStyle: travelStyle ?? this.travelStyle,
        interests: interests ?? this.interests,
        budgetTier: budgetTier ?? this.budgetTier,
        customBudget: customBudget ?? this.customBudget,
        transportPref: transportPref ?? this.transportPref,
        safety: safety ?? this.safety,
      );

  Map<String, dynamic> toMap() => {
        'travel_style': travelStyle.name,
        'interests': interests,
        'budget_tier': budgetTier.name,
        'custom_budget': customBudget,
        'transport_pref': transportPref.name,
        'safety_preferences': safety.toMap(),
      };
}
