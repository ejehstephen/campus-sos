enum NotificationCategory {
  emergency('Emergency'),
  updates('Updates'),
  safety('Safety');

  const NotificationCategory(this.label);
  final String label;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.createdAt,
    this.isRead = false,
    this.isLive = false,
    this.isResolvedBadge = false,
    this.incidentId,
  });

  final String id;
  final String title;
  final String message;
  final NotificationCategory category;
  final DateTime createdAt;
  final bool isRead;
  final bool isLive;
  final bool isResolvedBadge;
  final String? incidentId;

  AppNotification copyWith({
    String? id,
    String? title,
    String? message,
    NotificationCategory? category,
    DateTime? createdAt,
    bool? isRead,
    bool? isLive,
    bool? isResolvedBadge,
    String? incidentId,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      isLive: isLive ?? this.isLive,
      isResolvedBadge: isResolvedBadge ?? this.isResolvedBadge,
      incidentId: incidentId ?? this.incidentId,
    );
  }
}
