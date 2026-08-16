import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/services/notifications_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/app_notification.dart';

/// Bottom sheet rendered when the user taps the bell icon.
class NotificationsSheet extends ConsumerWidget {
  const NotificationsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NotificationsSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(notificationsProvider);
    final rr = context.rr;
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: rr.divider,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Text('Notifications',
                        style: Theme.of(context).textTheme.headlineMedium),
                    const Spacer(),
                    if (items.any((n) => !n.read))
                      TextButton(
                        onPressed: () => ref
                            .read(notificationsProvider.notifier)
                            .markAllRead(),
                        child: const Text('Mark all read'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.notifications_off_outlined,
                                size: 48, color: rr.textMuted),
                            const SizedBox(height: 8),
                            Text('No notifications yet.',
                                style: TextStyle(color: rr.textSecondary)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            Divider(color: rr.divider, height: 12),
                        itemBuilder: (_, i) => _Tile(item: items[i]),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Tile extends ConsumerWidget {
  final AppNotification item;
  const _Tile({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final rr = context.rr;
    final (icon, color) = switch (item.category) {
      AppNotificationCategory.trip => (Icons.route, scheme.primary),
      AppNotificationCategory.guide => (Icons.handshake_outlined, rr.roots),
      AppNotificationCategory.safety => (Icons.shield_outlined, rr.risk),
      AppNotificationCategory.message => (Icons.chat_bubble_outline, rr.ocean),
      AppNotificationCategory.system => (Icons.info_outline, rr.ocean),
    };
    return InkWell(
      onTap: () =>
          ref.read(notificationsProvider.notifier).markRead(item.id),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontWeight:
                                  item.read ? FontWeight.w600 : FontWeight.w700,
                              fontSize: 14),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (!item.read)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(item.body,
                      style:
                          TextStyle(color: rr.textSecondary, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(_relative(item.createdAt),
                      style:
                          TextStyle(color: rr.textMuted, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _relative(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat.MMMd().format(t);
  }
}
