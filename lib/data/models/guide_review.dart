/// A single public review left on a guide profile.
class GuideReview {
  final String id;
  final int rating; // 1..5
  final String comment;
  final String authorName;
  final String? authorAvatar;
  final DateTime createdAt;

  const GuideReview({
    required this.id,
    required this.rating,
    required this.comment,
    required this.authorName,
    required this.authorAvatar,
    required this.createdAt,
  });

  factory GuideReview.fromMap(Map<String, dynamic> m) {
    final user = m['user'] is Map
        ? (m['user'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    return GuideReview(
      id: (m['id'] as String?) ?? '',
      rating: ((m['rating'] as num?) ?? 5).toInt(),
      comment: (m['comment'] as String?) ?? '',
      authorName: (user['name'] as String?) ?? 'Traveller',
      authorAvatar: user['profileImage'] as String?,
      createdAt:
          DateTime.tryParse(m['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
