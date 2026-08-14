import '../../data/mock/mock_experiences.dart';
import '../../data/mock/mock_guides.dart';
import '../../data/mock/mock_destinations.dart';
import '../../data/mock/mock_stays.dart';
import '../../data/models/accommodation.dart';
import '../../data/models/experience.dart';
import '../../data/models/guide.dart';
import '../../data/models/itinerary.dart';
import '../../data/models/route_option.dart';
import '../../data/models/trip.dart';
import 'ai_trip_planner_service.dart';

/// Rule-based mock that mimics what the Python ML service would return.
/// Deliberately deterministic so the demo is reproducible.
class MockAiTripPlannerService implements AiTripPlannerService {
  @override
  Future<GeneratedItinerary> generate(TripRequest request) async {
    await Future.delayed(const Duration(milliseconds: 900));

    final places = MockDestinations.varkalaPlaces;
    final experiences = _selectExperiences(request);
    final stay = _pickStay(request);
    final guideMatch = _bestGuideMatch(request);
    final routes = _routesFor(request);
    final primary = _pickPrimaryRoute(routes, request.routePreference);
    final alternatives =
        routes.where((r) => r.id != primary.id).toList(growable: false);

    final days = _buildDays(request, places, experiences, stay);
    final estimatedBudget = _estimateBudget(
      days: days,
      route: primary,
      stayPerNight: stay.pricePerNightInr,
      nights: request.durationDays - 1,
      guide: guideMatch.guide,
    );

    final explanations = _buildExplanations(request, guideMatch, primary, stay);

    return GeneratedItinerary(
      id: 'itin_${DateTime.now().microsecondsSinceEpoch}',
      origin: request.origin,
      destination: request.destination,
      startDate: request.startDate,
      endDate: request.endDate,
      travellers: request.travellers,
      estimatedBudgetInr: estimatedBudget,
      routeScore: primary.routeScore,
      safetyIndicator: _safetyFromRoute(primary),
      rootsScore: 87,
      days: days,
      recommendedPlaces: places.take(6).toList(),
      recommendedExperiences: experiences.take(4).toList(),
      recommendedStay: stay,
      recommendedGuide: guideMatch,
      primaryRoute: primary,
      alternativeRoutes: alternatives,
      explanations: explanations,
    );
  }

  List<LocalExperience> _selectExperiences(TripRequest r) {
    final interestLC = r.interests.map((e) => e.toLowerCase()).toSet();
    final scored = MockExperiences.all.map((e) {
      int score = 0;
      for (final tag in interestLC) {
        if (e.category.toLowerCase().contains(tag)) score += 3;
        if (e.description.toLowerCase().contains(tag)) score += 1;
      }
      if (r.budgetInr > 0 && e.priceInr <= r.budgetInr ~/ 4) score += 1;
      return MapEntry(score, e);
    }).toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    return scored.map((e) => e.value).toList();
  }

  Accommodation _pickStay(TripRequest r) {
    final stays = MockStays.all.toList();
    stays.sort((a, b) {
      int aScore = a.rating.round() * 10;
      int bScore = b.rating.round() * 10;
      if (a.isCommunity) aScore += 5;
      if (b.isCommunity) bScore += 5;
      if (a.isVerified && r.safety.preferVerifiedGuides) aScore += 3;
      if (b.isVerified && r.safety.preferVerifiedGuides) bScore += 3;
      // budget alignment
      final perNightBudget = r.budgetInr ~/ (r.durationDays * 2).clamp(1, 12);
      final aDiff = (a.pricePerNightInr - perNightBudget).abs();
      final bDiff = (b.pricePerNightInr - perNightBudget).abs();
      aScore -= (aDiff ~/ 200);
      bScore -= (bDiff ~/ 200);
      return bScore.compareTo(aScore);
    });
    return stays.first;
  }

  GuideMatch _bestGuideMatch(TripRequest r) {
    final matches = MockGuides.all.map((g) => _scoreGuide(g, r)).toList()
      ..sort((a, b) => b.matchPercent.compareTo(a.matchPercent));
    return matches.first;
  }

  GuideMatch _scoreGuide(LocalGuide g, TripRequest r) {
    final reasons = <String>[];
    int score = 40;

    // Language overlap (assume English is universal for demo)
    if (g.languages.contains('English')) {
      score += 10;
      reasons.add('Speaks your language');
    }

    // Interest overlap
    final overlap = g.expertise
        .toSet()
        .intersection(r.interests.map((e) => _stripPlural(e)).toSet());
    if (overlap.isNotEmpty) {
      score += 5 * overlap.length;
      reasons.add('Matches your interests: ${overlap.join(', ')}');
    }

    // Budget fit
    final dailyBudget = r.budgetInr ~/ r.durationDays.clamp(1, 30);
    if (g.pricePerDayInr <= dailyBudget) {
      score += 8;
      reasons.add('Fits your budget');
    }

    // Verified
    if (g.isVerified) {
      score += 8;
      if (r.safety.preferVerifiedGuides) reasons.add('Verified guide');
    }

    // Women guide preference
    if (r.safety.preferWomenGuides && g.isWoman) {
      score += 10;
      reasons.add('Woman guide (per your preference)');
    } else if (r.safety.preferWomenGuides && !g.isWoman) {
      score -= 10;
    }

    // Availability
    if (g.availableForDemoDates) {
      score += 6;
      reasons.add('Available for your dates');
    }

    // Rating bump
    score += ((g.rating - 4.0) * 10).round();

    score = score.clamp(0, 99);
    return GuideMatch(guide: g, matchPercent: score, reasons: reasons);
  }

  String _stripPlural(String s) {
    final lower = s.toLowerCase();
    if (lower.endsWith('es')) return s.substring(0, s.length - 2);
    if (lower.endsWith('s')) return s.substring(0, s.length - 1);
    return s;
  }

  List<RouteOption> _routesFor(TripRequest r) {
    // Static Bangalore → Varkala demo options.
    return const [
      RouteOption(
        id: 'route_train_direct',
        mode: RouteMode.balanced,
        totalDuration: Duration(hours: 15, minutes: 40),
        distanceKm: 815,
        totalCostInr: 1450,
        routeScore: 91,
        safetyScore: 88,
        legs: [
          RouteLeg(
            mode: 'train',
            from: 'Bangalore (SBC)',
            to: 'Varkala Sivagiri (VAK)',
            duration: Duration(hours: 15, minutes: 10),
            costInr: 1350,
            note: 'Malabar Express — reserved 3AC',
          ),
          RouteLeg(
            mode: 'auto',
            from: 'Varkala Sivagiri',
            to: 'North Cliff',
            duration: Duration(minutes: 25),
            costInr: 100,
            note: 'Prepaid auto',
          ),
        ],
      ),
      RouteOption(
        id: 'route_train_scenic',
        mode: RouteMode.scenic,
        totalDuration: Duration(hours: 17, minutes: 20),
        distanceKm: 830,
        totalCostInr: 1650,
        routeScore: 86,
        safetyScore: 84,
        legs: [
          RouteLeg(
            mode: 'train',
            from: 'Bangalore (SBC)',
            to: 'Kollam (QLN)',
            duration: Duration(hours: 14, minutes: 40),
            costInr: 1200,
            note: 'Kanyakumari Express — coastal stretch',
          ),
          RouteLeg(
            mode: 'train',
            from: 'Kollam',
            to: 'Varkala Sivagiri',
            duration: Duration(minutes: 30),
            costInr: 100,
            note: 'Passenger — window seat, palm groves',
          ),
          RouteLeg(
            mode: 'auto',
            from: 'Varkala Sivagiri',
            to: 'North Cliff',
            duration: Duration(minutes: 25),
            costInr: 350,
            note: 'Book via app for a woman-driven auto (verified)',
          ),
        ],
      ),
      RouteOption(
        id: 'route_flight_taxi',
        mode: RouteMode.fastest,
        totalDuration: Duration(hours: 4, minutes: 30),
        distanceKm: 820,
        totalCostInr: 6900,
        routeScore: 88,
        safetyScore: 86,
        legs: [
          RouteLeg(
            mode: 'flight',
            from: 'BLR',
            to: 'TRV',
            duration: Duration(hours: 1, minutes: 25),
            costInr: 5200,
            note: 'IndiGo direct',
          ),
          RouteLeg(
            mode: 'taxi',
            from: 'TRV',
            to: 'Varkala North Cliff',
            duration: Duration(hours: 1, minutes: 25),
            costInr: 1700,
            note: 'Prepaid airport taxi',
          ),
        ],
      ),
      RouteOption(
        id: 'route_bus_train',
        mode: RouteMode.cheapest,
        totalDuration: Duration(hours: 18, minutes: 30),
        distanceKm: 810,
        totalCostInr: 1050,
        routeScore: 78,
        safetyScore: 74,
        legs: [
          RouteLeg(
            mode: 'bus',
            from: 'Bangalore',
            to: 'Ernakulam',
            duration: Duration(hours: 12),
            costInr: 800,
            note: 'KSRTC overnight sleeper',
          ),
          RouteLeg(
            mode: 'train',
            from: 'Ernakulam',
            to: 'Varkala Sivagiri',
            duration: Duration(hours: 5, minutes: 30),
            costInr: 250,
            note: 'Passenger — comfortable, ~5.5h',
          ),
        ],
      ),
      RouteOption(
        id: 'route_train_safety',
        mode: RouteMode.safetyFocused,
        totalDuration: Duration(hours: 16, minutes: 10),
        distanceKm: 815,
        totalCostInr: 1700,
        routeScore: 90,
        safetyScore: 94,
        legs: [
          RouteLeg(
            mode: 'train',
            from: 'Bangalore (SBC)',
            to: 'Varkala Sivagiri (VAK)',
            duration: Duration(hours: 15, minutes: 30),
            costInr: 1600,
            note: 'Reserved 2AC — well-lit coach, verified TT',
          ),
          RouteLeg(
            mode: 'auto',
            from: 'Varkala Sivagiri',
            to: 'North Cliff',
            duration: Duration(minutes: 25),
            costInr: 100,
            note: 'Verified auto with SOS number shared',
          ),
        ],
      ),
    ];
  }

  RouteOption _pickPrimaryRoute(List<RouteOption> options, String preference) {
    RouteMode target;
    switch (preference) {
      case 'fastest':
        target = RouteMode.fastest;
        break;
      case 'cheapest':
        target = RouteMode.cheapest;
        break;
      case 'scenic':
        target = RouteMode.scenic;
        break;
      case 'safety-focused':
      case 'safety_focused':
      case 'safety':
        target = RouteMode.safetyFocused;
        break;
      default:
        target = RouteMode.balanced;
    }
    return options.firstWhere((o) => o.mode == target,
        orElse: () => options.first);
  }

  SafetyIndicator _safetyFromRoute(RouteOption r) {
    if (r.safetyScore >= 85) return SafetyIndicator.high;
    if (r.safetyScore >= 70) return SafetyIndicator.moderate;
    return SafetyIndicator.caution;
  }

  int _estimateBudget({
    required List<ItineraryDay> days,
    required RouteOption route,
    required int stayPerNight,
    required int nights,
    required LocalGuide guide,
  }) {
    final activityCost = days.fold<int>(0, (sum, d) => sum + d.dayCost);
    final stayCost = stayPerNight * nights.clamp(1, 30);
    // Roughly assume a guide on 1 day for the demo scenario.
    final guideCost = guide.pricePerDayInr;
    return route.totalCostInr + activityCost + stayCost + guideCost;
  }

  List<ItineraryDay> _buildDays(
    TripRequest r,
    List<dynamic> places,
    List<LocalExperience> experiences,
    Accommodation stay,
  ) {
    final days = <ItineraryDay>[];
    for (int i = 0; i < r.durationDays; i++) {
      final date = r.startDate.add(Duration(days: i));
      days.add(ItineraryDay(date: date, activities: _buildDay(i, date, r, stay)));
    }
    return days;
  }

  List<ItineraryActivity> _buildDay(
    int dayIndex,
    DateTime date,
    TripRequest r,
    Accommodation stay,
  ) {
    DateTime at(int h, [int m = 0]) =>
        DateTime(date.year, date.month, date.day, h, m);

    if (dayIndex == 0) {
      return [
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_arrival',
          kind: ActivityKind.travel,
          title: 'Arrive at Varkala Sivagiri',
          subtitle: 'From ${r.origin} · train',
          time: at(9, 40),
          duration: const Duration(minutes: 30),
          approxCostInr: 100,
          locationName: 'Varkala Sivagiri Station',
          safety: SafetyIndicator.high,
        ),
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_checkin',
          kind: ActivityKind.checkIn,
          title: 'Check-in at ${stay.name}',
          subtitle: stay.location,
          time: at(11, 0),
          duration: const Duration(minutes: 45),
          approxCostInr: 0,
          locationName: stay.name,
          safety: SafetyIndicator.high,
          localTip: 'Ask hosts for their homemade banana chips.',
        ),
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_cliff',
          kind: ActivityKind.sightsee,
          title: 'Varkala North Cliff walk',
          subtitle: 'Panoramic viewpoint',
          time: at(15, 30),
          duration: const Duration(hours: 2),
          approxCostInr: 0,
          locationName: 'North Cliff',
          safety: SafetyIndicator.high,
          localTip: 'Cafes get busy after 5pm — arrive by 3.30 for cliff seats.',
        ),
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_sunset',
          kind: ActivityKind.experience,
          title: 'Sunset at Papanasam Beach',
          subtitle: 'Golden hour · low-tide walk',
          time: at(18, 0),
          duration: const Duration(minutes: 60),
          approxCostInr: 0,
          locationName: 'Papanasam Beach',
          safety: SafetyIndicator.high,
        ),
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_dinner',
          kind: ActivityKind.meal,
          title: 'Seafood dinner at cliff shack',
          subtitle: 'Kerala style',
          time: at(20, 0),
          duration: const Duration(minutes: 90),
          approxCostInr: 600,
          locationName: 'North Cliff',
          safety: SafetyIndicator.high,
          localTip: 'Ask for the day\'s karimeen, not the frozen prawns.',
        ),
      ];
    }
    if (dayIndex == 1) {
      return [
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_yoga',
          kind: ActivityKind.experience,
          title: 'Sunrise yoga on the cliff',
          subtitle: 'With Priya',
          time: at(6, 30),
          duration: const Duration(hours: 1, minutes: 15),
          approxCostInr: 400,
          locationName: 'North Cliff Yoga Shala',
          safety: SafetyIndicator.high,
        ),
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_temple',
          kind: ActivityKind.sightsee,
          title: 'Janardanaswamy Temple',
          subtitle: '2000-year-old Vishnu temple',
          time: at(9, 30),
          duration: const Duration(minutes: 45),
          approxCostInr: 0,
          locationName: 'Janardanaswamy Temple',
          safety: SafetyIndicator.high,
          localTip: 'Cover shoulders. Photography inside is restricted.',
        ),
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_market',
          kind: ActivityKind.experience,
          title: 'Local market food walk',
          subtitle: 'With Anjali',
          time: at(11, 0),
          duration: const Duration(hours: 2),
          approxCostInr: 700,
          locationName: 'Varkala Bazaar',
          safety: SafetyIndicator.high,
          localTip: '8 stops. Come hungry, skip breakfast.',
        ),
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_kappil',
          kind: ActivityKind.experience,
          title: 'Kappil backwater canoe',
          subtitle: '8km north',
          time: at(15, 30),
          duration: const Duration(hours: 2),
          approxCostInr: 800,
          locationName: 'Kappil Lake',
          safety: SafetyIndicator.moderate,
          localTip: 'Return before dusk — road is quiet after dark.',
        ),
        ItineraryActivity(
          id: 'a_${date.millisecondsSinceEpoch}_kathakali',
          kind: ActivityKind.experience,
          title: 'Sunset Kathakali performance',
          subtitle: 'Classical Kerala art form',
          time: at(19, 30),
          duration: const Duration(hours: 1, minutes: 30),
          approxCostInr: 450,
          locationName: 'Sivagiri Cultural Centre',
          safety: SafetyIndicator.high,
        ),
      ];
    }
    return [
      ItineraryActivity(
        id: 'a_${date.millisecondsSinceEpoch}_ayurveda',
        kind: ActivityKind.experience,
        title: 'Classical Ayurveda massage',
        subtitle: 'Sree Ayurveda',
        time: at(9, 0),
        duration: const Duration(hours: 1, minutes: 30),
        approxCostInr: 1500,
        locationName: 'Odayam',
        safety: SafetyIndicator.high,
      ),
      ItineraryActivity(
        id: 'a_${date.millisecondsSinceEpoch}_lunch',
        kind: ActivityKind.meal,
        title: 'Homestay lunch',
        subtitle: 'Kerala thali',
        time: at(13, 0),
        duration: const Duration(minutes: 60),
        approxCostInr: 350,
        locationName: 'Homestay',
        safety: SafetyIndicator.high,
      ),
      ItineraryActivity(
        id: 'a_${date.millisecondsSinceEpoch}_checkout',
        kind: ActivityKind.travel,
        title: 'Return train from Varkala Sivagiri',
        subtitle: 'Overnight to ${r.origin}',
        time: at(18, 20),
        duration: const Duration(hours: 15),
        approxCostInr: 1350,
        locationName: 'Varkala Sivagiri Station',
        safety: SafetyIndicator.high,
      ),
    ];
  }

  List<String> _buildExplanations(
    TripRequest r,
    GuideMatch guide,
    RouteOption route,
    Accommodation stay,
  ) {
    final out = <String>[];
    out.add('Fits your ₹${r.budgetInr} budget');
    if (r.interests.map((e) => e.toLowerCase()).contains('beaches')) {
      out.add('Matches your beach preference');
    }
    if (r.interests.map((e) => e.toLowerCase()).contains('food')) {
      out.add('Matches your interest in local food');
    }
    if (r.interests.map((e) => e.toLowerCase()).contains('culture')) {
      out.add('Includes cultural experiences (Kathakali, temple walk)');
    }
    if (r.safety.avoidLateNightTravel) {
      out.add('Avoids late-night travel — arrival & departure in daylight');
    }
    if (r.safety.preferVerifiedGuides && guide.guide.isVerified) {
      out.add('Uses a verified local guide (${guide.guide.name})');
    }
    if (r.safety.preferWomenGuides && guide.guide.isWoman) {
      out.add('Guide is a woman, per your preference');
    }
    if (route.mode == RouteMode.safetyFocused) {
      out.add('Route optimized for safety (well-lit, populated)');
    }
    out.add('Minimizes unnecessary travel between stops');
    out.add('Fits within your ${r.durationDays}-day window');
    if (stay.isCommunity) {
      out.add('Community-run stay — money stays local');
    }
    return out;
  }
}
