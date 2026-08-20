import 'package:flutter/foundation.dart';

import 'accommodation.dart';
import 'destination.dart';
import 'experience.dart';
import 'guide.dart';
import 'route_option.dart';

enum SafetyIndicator { high, moderate, caution }

extension SafetyIndicatorLabel on SafetyIndicator {
  String get label => switch (this) {
        SafetyIndicator.high => 'High',
        SafetyIndicator.moderate => 'Moderate',
        SafetyIndicator.caution => 'Caution',
      };
}

enum ActivityKind { travel, checkIn, sightsee, meal, experience, rest }

@immutable
class ItineraryActivity {
  final String id;
  final ActivityKind kind;
  final String title;
  final String subtitle;
  final DateTime time;
  final Duration duration;
  final double? distanceKm;
  final int approxCostInr;
  final String? locationName;
  final double? lat;
  final double? lng;
  final SafetyIndicator safety;
  final String? localTip;
  final String? placeId;
  final bool visited;

  const ItineraryActivity({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.duration,
    this.distanceKm,
    required this.approxCostInr,
    this.locationName,
    this.lat,
    this.lng,
    this.safety = SafetyIndicator.high,
    this.localTip,
    this.placeId,
    this.visited = false,
  });

  ItineraryActivity copyWith({
    String? title,
    String? subtitle,
    DateTime? time,
    Duration? duration,
    int? approxCostInr,
    SafetyIndicator? safety,
    bool? visited,
  }) =>
      ItineraryActivity(
        id: id,
        kind: kind,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        time: time ?? this.time,
        duration: duration ?? this.duration,
        distanceKm: distanceKm,
        approxCostInr: approxCostInr ?? this.approxCostInr,
        locationName: locationName,
        lat: lat,
        lng: lng,
        safety: safety ?? this.safety,
        localTip: localTip,
        placeId: placeId,
        visited: visited ?? this.visited,
      );

  /// Used after a successful backend POST to swap the client-side UUID for
  /// the server-issued id.
  ItineraryActivity copyWithId(String newId) => ItineraryActivity(
        id: newId,
        kind: kind,
        title: title,
        subtitle: subtitle,
        time: time,
        duration: duration,
        distanceKm: distanceKm,
        approxCostInr: approxCostInr,
        locationName: locationName,
        lat: lat,
        lng: lng,
        safety: safety,
        localTip: localTip,
        placeId: placeId,
        visited: visited,
      );
}

@immutable
class ItineraryDay {
  /// Server-issued id when this day exists on the backend. Null for
  /// mock/offline-only days. Used for single-item POST which requires
  /// `tripDayId`.
  final String? serverId;
  final DateTime date;
  final List<ItineraryActivity> activities;

  const ItineraryDay({
    this.serverId,
    required this.date,
    required this.activities,
  });

  int get dayCost => activities.fold(0, (sum, a) => sum + a.approxCostInr);

  ItineraryDay copyWith({
    String? serverId,
    DateTime? date,
    List<ItineraryActivity>? activities,
  }) =>
      ItineraryDay(
        serverId: serverId ?? this.serverId,
        date: date ?? this.date,
        activities: activities ?? this.activities,
      );
}

@immutable
class GeneratedItinerary {
  final String id;
  final String origin;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final int travellers;
  final int estimatedBudgetInr;
  final int routeScore; // 0..100
  final SafetyIndicator safetyIndicator;
  final int rootsScore;
  final List<ItineraryDay> days;
  final List<PlaceOfInterest> recommendedPlaces;
  final List<LocalExperience> recommendedExperiences;
  // Nullable — populated when the backend planner supplies them, absent
  // when parsing a stored trip summary. UI must degrade gracefully.
  final Accommodation? recommendedStay;
  final GuideMatch? recommendedGuide;
  final RouteOption? primaryRoute;
  final List<RouteOption> alternativeRoutes;
  final List<String> explanations;
  // 'ml-v1' when the Python roots_ml service produced this plan; 'mock'
  // when the backend fell back to its deterministic mock.
  final String? source;

  const GeneratedItinerary({
    required this.id,
    required this.origin,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.travellers,
    required this.estimatedBudgetInr,
    required this.routeScore,
    required this.safetyIndicator,
    required this.rootsScore,
    required this.days,
    this.recommendedPlaces = const [],
    this.recommendedExperiences = const [],
    this.recommendedStay,
    this.recommendedGuide,
    this.primaryRoute,
    this.alternativeRoutes = const [],
    this.explanations = const [],
    this.source,
  });

  int get durationDays => days.length;

  GeneratedItinerary copyWith({
    List<ItineraryDay>? days,
  }) =>
      GeneratedItinerary(
        id: id,
        origin: origin,
        destination: destination,
        startDate: startDate,
        endDate: endDate,
        travellers: travellers,
        estimatedBudgetInr: estimatedBudgetInr,
        routeScore: routeScore,
        safetyIndicator: safetyIndicator,
        rootsScore: rootsScore,
        days: days ?? this.days,
        recommendedPlaces: recommendedPlaces,
        recommendedExperiences: recommendedExperiences,
        recommendedStay: recommendedStay,
        recommendedGuide: recommendedGuide,
        primaryRoute: primaryRoute,
        alternativeRoutes: alternativeRoutes,
        explanations: explanations,
        source: source,
      );
}
