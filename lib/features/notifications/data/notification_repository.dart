import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_provider.dart';

// ─── Model ────────────────────────────────────────────────────────────────────

class NotificationItem {
  final int id;
  final String type;
  final String title;
  final String message;
  final String? entityType;
  final int? entityId;
  final bool isRead;
  final DateTime createdAt;

  NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.entityType,
    this.entityId,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) => NotificationItem(
        id: json['id'] as int,
        type: json['type'] as String,
        title: json['title'] as String,
        message: json['message'] as String,
        entityType: json['entityType'] as String?,
        entityId: json['entityId'] as int?,
        isRead: json['isRead'] as bool,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  NotificationItem copyWith({bool? isRead}) => NotificationItem(
        id: id,
        type: type,
        title: title,
        message: message,
        entityType: entityType,
        entityId: entityId,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );
}

// ─── Repository ───────────────────────────────────────────────────────────────

class NotificationRepository {
  final dynamic _api;

  NotificationRepository(this._api);

  Future<List<NotificationItem>> getNotifications({int page = 0, int size = 30}) async {
    final response = await _api.get('/notifications', params: {'page': '$page', 'size': '$size'});
    final data = response.data as Map<String, dynamic>;
    final content = data['content'] as List<dynamic>;
    return content
        .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<int> getUnreadCount() async {
    final response = await _api.get('/notifications/count');
    final data = response.data as Map<String, dynamic>;
    return data['unreadCount'] as int;
  }

  Future<void> markAsRead(int id) async {
    await _api.patch('/notifications/$id/read');
  }

  Future<void> markAllAsRead() async {
    await _api.patch('/notifications/read-all');
  }
}

// ─── Providers ────────────────────────────────────────────────────────────────

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final api = ref.read(apiClientProvider);
  return NotificationRepository(api);
});

// Unread count — polled via AutoDisposeProvider + periodic refresh
final unreadCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final repo = ref.read(notificationRepositoryProvider);
  return repo.getUnreadCount();
});
