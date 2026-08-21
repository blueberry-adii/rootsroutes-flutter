import '../api/api_client.dart';
import '../api/safe_parse.dart';
import '../models/app_notification.dart';

/// `GET/PATCH/POST /notifications` — server-persisted notification feed.
/// Backend-only. UI merges these with the in-memory feed (immediate
/// events the app emits locally).
class NotificationsRepository {
  final ApiClient _api;

  const NotificationsRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  Future<List<AppNotification>> list() async {
    try {
      final r = await _api.getList('/notifications');
      return safeParseList(r.data, _parse, tag: 'notifications');
    } catch (_) {
      return const [];
    }
  }

  Future<bool> markRead(String id) async {
    try {
      await _api.patch('/notifications/$id/read');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markAllRead() async {
    try {
      await _api.post('/notifications/read-all');
      return true;
    } catch (_) {
      return false;
    }
  }

  AppNotification _parse(Map<String, dynamic> m) {
    // Backend sends `type` (enum) and `message`. Older mock rows may still
    // use `category`/`body` — accept both.
    final raw = (m['type'] as String?) ?? (m['category'] as String?);
    final category = switch (raw?.toUpperCase()) {
      'GUIDE' || 'GUIDE_REQUEST' => AppNotificationCategory.guide,
      'SAFETY' => AppNotificationCategory.safety,
      'TRIP' => AppNotificationCategory.trip,
      'MESSAGE' => AppNotificationCategory.message,
      _ => AppNotificationCategory.system,
    };
    return AppNotification(
      id: m['id'] as String? ?? '',
      category: category,
      title: (m['title'] as String?) ?? 'Notification',
      body: (m['message'] as String?) ?? (m['body'] as String?) ?? '',
      createdAt: DateTime.tryParse(m['createdAt'] as String? ?? '') ??
          DateTime.now(),
      read: (m['isRead'] as bool?) ?? m['readAt'] != null,
      data: m['data'] as Map<String, dynamic>?,
    );
  }
}
