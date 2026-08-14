class Destination {
  final String id;
  final String name;
  final String region;
  final String tagline;
  final String description;
  final String imageUrl;
  final double lat;
  final double lng;
  final List<String> categories;
  final double rating;
  final int rootsScore;
  final int safetyScore;

  const Destination({
    required this.id,
    required this.name,
    required this.region,
    required this.tagline,
    required this.description,
    required this.imageUrl,
    required this.lat,
    required this.lng,
    required this.categories,
    required this.rating,
    required this.rootsScore,
    required this.safetyScore,
  });
}

class PlaceOfInterest {
  final String id;
  final String destinationId;
  final String name;
  final String category;
  final String imageUrl;
  final double rating;
  final Duration visitDuration;
  final String bestTime;
  final int approxCostInr;
  final double lat;
  final double lng;
  final String description;
  final int safetyScore;
  final int rootsScore;

  const PlaceOfInterest({
    required this.id,
    required this.destinationId,
    required this.name,
    required this.category,
    required this.imageUrl,
    required this.rating,
    required this.visitDuration,
    required this.bestTime,
    required this.approxCostInr,
    required this.lat,
    required this.lng,
    required this.description,
    required this.safetyScore,
    required this.rootsScore,
  });
}
