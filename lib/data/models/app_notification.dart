enum AppNotificationCategory { trip, guide, safety, system, message }

class AppNotification {
  final String id;
  final AppNotificationCategory category;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;
  final Map<String, Object?>? data;

  const AppNotification({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
    this.data,
  });

  AppNotification markRead() => AppNotification(
        id: id,
        category: category,
        title: title,
        body: body,
        createdAt: createdAt,
        read: true,
        data: data,
      );
}
