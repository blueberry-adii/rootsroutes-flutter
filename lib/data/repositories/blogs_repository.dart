import '../api/api_client.dart';
import '../api/safe_parse.dart';
import '../models/trip_blog.dart';

/// Backend-only blogs + reward-points repository. Throws [ApiException] on
/// read failure so screens can surface a retry. Write returns the created
/// blog + updated point balance.
class BlogsRepository {
  final ApiClient _api;

  const BlogsRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  Future<List<TripBlog>> feed({String? userId, int limit = 20}) async {
    final r = await _api.getList('/blogs', query: {
      'userId': ?userId,
      'limit': limit,
    });
    return safeParseList(r.data, TripBlog.fromMap, tag: 'blogs');
  }

  Future<List<TripBlog>> mine() async {
    final r = await _api.getList('/blogs/mine');
    return safeParseList(r.data, TripBlog.fromMap, tag: 'my_blogs');
  }

  /// Fetch the blog for a given trip. Returns null when none exists yet.
  Future<TripBlog?> byTrip(String tripId) async {
    try {
      final data = await _api.getData('/blogs/trips/$tripId');
      if (data is! Map<String, dynamic>) return null;
      return TripBlog.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  /// POST /blogs/trips/:tripId — write the blog and collect points.
  /// Returns the created [BlogSubmission], or throws [ApiException] on
  /// server-side rejection (e.g. blog already exists → 409).
  Future<BlogSubmission> submit({
    required String tripId,
    required String title,
    required String body,
    String? coverImageUrl,
    List<String>? photos,
  }) async {
    final data = await _api.post('/blogs/trips/$tripId', body: {
      'title': title,
      'body': body,
      'coverImageUrl': ?coverImageUrl,
      'photos': ?photos,
    });
    final map = data as Map<String, dynamic>? ?? const {};
    return BlogSubmission(
      blog: TripBlog.fromMap(
          (map['blog'] as Map?)?.cast<String, dynamic>() ?? const {}),
      pointsAwarded: ((map['pointsAwarded'] as num?) ?? 0).toInt(),
      totalPoints: ((map['totalPoints'] as num?) ?? 0).toInt(),
    );
  }

  /// GET /blogs/me/points — current reward balance.
  Future<int> myPoints() async {
    try {
      final data = await _api.getData('/blogs/me/points');
      if (data is! Map<String, dynamic>) return 0;
      return ((data['points'] as num?) ?? 0).toInt();
    } catch (_) {
      return 0;
    }
  }
}

class BlogSubmission {
  final TripBlog blog;
  final int pointsAwarded;
  final int totalPoints;

  const BlogSubmission({
    required this.blog,
    required this.pointsAwarded,
    required this.totalPoints,
  });
}
