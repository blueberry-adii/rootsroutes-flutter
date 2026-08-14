import '../api/api_client.dart';
import '../api/safe_parse.dart';
import '../models/app_notification.dart';

/// `GET/PATCH/POST /notifications` — server-persisted notification feed.
///
/// Falls back to empty/false when offline. UI merges these with the
/// in-memory feed (immediate events emitted by the app itself).
class NotificationsRepository {
  final ApiClient? api;
  final bool live;

  const NotificationsRepository({this.api, this.live = false});

  Future<List<AppNotification>> list() async {
    final api = this.api;
    if (!live || api == null) return const [];
    try {
      final r = await api.getList('/notifications');
      return safeParseList(r.data, _parse, tag: 'notifications');
    } catch (_) {
      return const [];
    }
  }

  Future<bool> markRead(String id) async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.patch('/notifications/$id/read');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markAllRead() async {
    final api = this.api;
    if (!live || api == null) return false;
    try {
      await api.post('/notifications/read-all');
      return true;
    } catch (_) {
      return false;
    }
  }

  AppNotification _parse(Map<String, dynamic> m) {
    final category = switch ((m['category'] as String?)?.toUpperCase()) {
      'GUIDE' || 'GUIDE_REQUEST' => AppNotificationCategory.guide,
      'SAFETY' => AppNotificationCategory.safety,
      'TRIP' => AppNotificationCategory.trip,
      _ => AppNotificationCategory.system,
    };
    return AppNotification(
      id: m['id'] as String? ?? '',
      category: category,
      title: (m['title'] as String?) ?? 'Notification',
      body: (m['body'] as String?) ?? '',
      createdAt: DateTime.tryParse(m['createdAt'] as String? ?? '') ??
          DateTime.now(),
      read: (m['isRead'] as bool?) ?? m['readAt'] != null,
      data: m['data'] as Map<String, dynamic>?,
    );
  }
}
