import 'itinerary.dart';
import 'tourist_preferences.dart';

enum TripStatus { planned, active, completed, cancelled }

class TripRequest {
  final String origin;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final int travellers;
  final TravelStyle travelStyle;
  final List<String> interests;
  final int budgetInr;
  final TransportPref transport;
  final String routePreference; // fastest, cheapest, scenic, safety, balanced
  final SafetyPreferences safety;

  const TripRequest({
    required this.origin,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.travellers,
    required this.travelStyle,
    required this.interests,
    required this.budgetInr,
    required this.transport,
    required this.routePreference,
    required this.safety,
  });

  int get durationDays =>
      endDate.difference(startDate).inDays.clamp(1, 30) + 1;

  Map<String, dynamic> toApiPayload() => {
        'origin': origin,
        'destination': destination,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'budget': budgetInr,
        'travellers': travellers,
        'travel_style': travelStyle.name,
        'interests': interests,
        'transport': transport.name,
        'route_preference': routePreference,
        'safety_preferences': safety.toMap(),
      };
}

class Trip {
  final String id;
  final String userId;
  final TripRequest request;
  final GeneratedItinerary itinerary;
  final TripStatus status;
  final DateTime createdAt;

  const Trip({
    required this.id,
    required this.userId,
    required this.request,
    required this.itinerary,
    required this.status,
    required this.createdAt,
  });

  Trip copyWith({
    TripStatus? status,
    GeneratedItinerary? itinerary,
  }) =>
      Trip(
        id: id,
        userId: userId,
        request: request,
        itinerary: itinerary ?? this.itinerary,
        status: status ?? this.status,
        createdAt: createdAt,
      );
}
