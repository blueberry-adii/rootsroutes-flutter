import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/app_notification.dart';
import '../../data/repositories/notifications_repository.dart';
import 'providers.dart';

/// Notification feed = server-persisted rows (source of truth) + immediate
/// local events (things the app itself just did — trip created, guide
/// requested, SOS, etc). Server events dominate on refresh; local events
/// survive until app restart.
///
/// Read-marks: `markRead` and `markAllRead` optimistically update local
/// state, then persist via the backend when live.
class NotificationsController extends StateNotifier<List<AppNotification>> {
  final Ref _ref;
  NotificationsController(this._ref) : super(_seed());

  static const _uuid = Uuid();

  static List<AppNotification> _seed() {
    final now = DateTime.now();
    return [
      AppNotification(
        id: _uuid.v4(),
        category: AppNotificationCategory.system,
        title: 'Welcome to Roots & Routes',
        body: 'Plan a Varkala trip, meet a local guide, travel safely.',
        createdAt: now.subtract(const Duration(minutes: 3)),
      ),
    ];
  }

  /// Hydrate from backend `GET /notifications` and merge into state.
  /// Server rows override local rows with matching ids.
  Future<void> hydrate() async {
    final NotificationsRepository repo = _ref.read(notificationsRepoProvider);
    final serverList = await repo.list();
    if (serverList.isEmpty) return;
    final byId = <String, AppNotification>{};
    for (final n in state) {
      byId[n.id] = n;
    }
    for (final n in serverList) {
      byId[n.id] = n;
    }
    final merged = byId.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = merged;
  }

  void push({
    required AppNotificationCategory category,
    required String title,
    required String body,
    Map<String, Object?>? data,
  }) {
    state = [
      AppNotification(
        id: _uuid.v4(),
        category: category,
        title: title,
        body: body,
        createdAt: DateTime.now(),
        data: data,
      ),
      ...state,
    ];
  }

  Future<void> markAllRead() async {
    // Optimistic.
    state = state.map((n) => n.markRead()).toList();
    await _ref.read(notificationsRepoProvider).markAllRead();
  }

  Future<void> markRead(String id) async {
    state = state.map((n) => n.id == id ? n.markRead() : n).toList();
    await _ref.read(notificationsRepoProvider).markRead(id);
  }

  int get unreadCount => state.where((n) => !n.read).length;
}

final notificationsProvider =
    StateNotifierProvider<NotificationsController, List<AppNotification>>(
        (ref) => NotificationsController(ref));

/// Convenience: unread count for the bell badge.
final unreadNotificationsProvider = Provider<int>((ref) {
  return ref.watch(notificationsProvider).where((n) => !n.read).length;
});
