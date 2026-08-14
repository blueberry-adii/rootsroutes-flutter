class TripReview {
  final String tripId;
  final int routeStars;
  final int guideStars;
  final int placesStars;
  final int safetyStars;
  final int costAccuracyStars;
  final String? text;
  final DateTime createdAt;

  const TripReview({
    required this.tripId,
    required this.routeStars,
    required this.guideStars,
    required this.placesStars,
    required this.safetyStars,
    required this.costAccuracyStars,
    this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'trip_id': tripId,
        'route_stars': routeStars,
        'guide_stars': guideStars,
        'places_stars': placesStars,
        'safety_stars': safetyStars,
        'cost_accuracy_stars': costAccuracyStars,
        'text': text,
        'created_at': createdAt.toIso8601String(),
      };
}
