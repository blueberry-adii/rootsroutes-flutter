class LocalExperience {
  final String id;
  final String name;
  final String category;
  final String provider;
  final String imageUrl;
  final Duration duration;
  final int priceInr;
  final double rating;
  final int rootsScore;
  final String description;

  const LocalExperience({
    required this.id,
    required this.name,
    required this.category,
    required this.provider,
    required this.imageUrl,
    required this.duration,
    required this.priceInr,
    required this.rating,
    required this.rootsScore,
    required this.description,
  });
}
