class AppNotificationItem {
  final int id;
  final String userId;
  final String module;
  final String entityId;
  final String title;
  final String body;
  final String payload;
  final String? plantId;
  final String targetRoute;
  final bool isRead;
  final String status;
  final DateTime? scheduledAt;
  final DateTime createdAt;

  const AppNotificationItem({
    required this.id,
    required this.userId,
    required this.module,
    required this.entityId,
    required this.title,
    required this.body,
    required this.payload,
    this.plantId,
    required this.targetRoute,
    this.isRead = false,
    this.status = 'scheduled',
    this.scheduledAt,
    required this.createdAt,
  });

  AppNotificationItem copyWith({
    int? id,
    String? userId,
    String? module,
    String? entityId,
    String? title,
    String? body,
    String? payload,
    String? plantId,
    String? targetRoute,
    bool? isRead,
    String? status,
    DateTime? scheduledAt,
    DateTime? createdAt,
  }) {
    return AppNotificationItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      module: module ?? this.module,
      entityId: entityId ?? this.entityId,
      title: title ?? this.title,
      body: body ?? this.body,
      payload: payload ?? this.payload,
      plantId: plantId ?? this.plantId,
      targetRoute: targetRoute ?? this.targetRoute,
      isRead: isRead ?? this.isRead,
      status: status ?? this.status,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory AppNotificationItem.fromMap(Map<String, dynamic> row) {
    final scheduledStr = row['scheduled_at'] as String?;
    return AppNotificationItem(
      id: (row['id'] as num).toInt(),
      userId: (row['user_id'] as String?) ?? '',
      module: (row['module'] as String?) ?? '',
      entityId: (row['entity_id'] as String?) ?? '',
      title: (row['title'] as String?) ?? '',
      body: (row['body'] as String?) ?? '',
      payload: (row['payload'] as String?) ?? '',
      plantId: row['plant_id'] as String?,
      targetRoute: (row['target_route'] as String?) ?? '',
      isRead: (row['is_read'] as int?) == 1,
      status: (row['status'] as String?) ?? 'scheduled',
      scheduledAt: scheduledStr != null && scheduledStr.isNotEmpty
          ? DateTime.tryParse(scheduledStr)
          : null,
      createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
