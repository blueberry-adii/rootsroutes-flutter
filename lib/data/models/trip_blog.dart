/// Post-trip blog / experience story a traveller wrote about their trip.
class TripBlog {
  final String id;
  final String userId;
  final String tripId;
  final String title;
  final String body;
  final String? coverImageUrl;
  final List<String> photos;
  final int pointsAwarded;
  final DateTime createdAt;

  // Optional joined data — present when returned by the feed or by
  // /blogs/trips/:id endpoints. Null on /blogs/mine responses.
  final BlogAuthor? author;
  final BlogTripSummary? trip;

  const TripBlog({
    required this.id,
    required this.userId,
    required this.tripId,
    required this.title,
    required this.body,
    required this.coverImageUrl,
    required this.photos,
    required this.pointsAwarded,
    required this.createdAt,
    this.author,
    this.trip,
  });

  factory TripBlog.fromMap(Map<String, dynamic> m) {
    final rawPhotos = m['photos'];
    final photos = rawPhotos is List
        ? rawPhotos.whereType<String>().toList()
        : const <String>[];
    return TripBlog(
      id: m['id'] as String? ?? '',
      userId: m['userId'] as String? ?? '',
      tripId: m['tripId'] as String? ?? '',
      title: m['title'] as String? ?? '',
      body: m['body'] as String? ?? '',
      coverImageUrl: m['coverImageUrl'] as String?,
      photos: photos,
      pointsAwarded: ((m['pointsAwarded'] as num?) ?? 0).toInt(),
      createdAt:
          DateTime.tryParse(m['createdAt'] as String? ?? '') ?? DateTime.now(),
      author: m['user'] is Map
          ? BlogAuthor.fromMap((m['user'] as Map).cast<String, dynamic>())
          : null,
      trip: m['trip'] is Map
          ? BlogTripSummary.fromMap((m['trip'] as Map).cast<String, dynamic>())
          : null,
    );
  }
}

class BlogAuthor {
  final String id;
  final String name;
  final String? profileImage;

  const BlogAuthor({
    required this.id,
    required this.name,
    required this.profileImage,
  });

  factory BlogAuthor.fromMap(Map<String, dynamic> m) => BlogAuthor(
        id: m['id'] as String? ?? '',
        name: m['name'] as String? ?? 'Traveller',
        profileImage: m['profileImage'] as String?,
      );
}

class BlogTripSummary {
  final String origin;
  final String destination;
  final DateTime? startDate;
  final DateTime? endDate;

  const BlogTripSummary({
    required this.origin,
    required this.destination,
    required this.startDate,
    required this.endDate,
  });

  factory BlogTripSummary.fromMap(Map<String, dynamic> m) => BlogTripSummary(
        origin: m['origin'] as String? ?? '',
        destination: m['destination'] as String? ?? '',
        startDate: DateTime.tryParse(m['startDate'] as String? ?? ''),
        endDate: DateTime.tryParse(m['endDate'] as String? ?? ''),
      );
}
