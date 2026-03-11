import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/notification_repository.dart';

// Provider for the full notification list
final _notificationsProvider =
    FutureProvider.autoDispose<List<NotificationItem>>((ref) async {
  final repo = ref.read(notificationRepositoryProvider);
  return repo.getNotifications();
});

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(_notificationsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Notifications',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0A1628),
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(notificationRepositoryProvider).markAllAsRead();
              ref.invalidate(_notificationsProvider);
              ref.invalidate(unreadCountProvider);
            },
            child: const Text('Tout lire',
                style: TextStyle(color: Color(0xFF1677FF), fontSize: 13)),
          ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (notifications) {
          if (notifications.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_none_rounded,
                      size: 64, color: Color(0xFFCDD5DF)),
                  SizedBox(height: 16),
                  Text('Aucune notification',
                      style: TextStyle(
                          color: Color(0xFF8A9BB0),
                          fontSize: 16,
                          fontWeight: FontWeight.w500)),
                  SizedBox(height: 8),
                  Text('Vous êtes à jour !',
                      style: TextStyle(color: Color(0xFFB0BEC5), fontSize: 13)),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(_notificationsProvider);
              ref.invalidate(unreadCountProvider);
            },
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final n = notifications[index];
                return _NotificationTile(
                  notification: n,
                  onTap: () async {
                    if (!n.isRead) {
                      await ref.read(notificationRepositoryProvider).markAsRead(n.id);
                      ref.invalidate(_notificationsProvider);
                      ref.invalidate(unreadCountProvider);
                    }
                    if (n.entityType == 'INVOICE' && n.entityId != null) {
                      context.push('/invoices/${n.entityId}');
                    } else if (n.entityType == 'QUOTE' && n.entityId != null) {
                      context.push('/quotes/${n.entityId}');
                    }
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationItem notification;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: notification.isRead ? Colors.white : const Color(0xFFEFF5FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: notification.isRead
              ? const Color(0xFFE8ECF0)
              : const Color(0xFFBAD7FF),
        ),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _typeColor(notification.type).withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(_typeIcon(notification.type),
                style: const TextStyle(fontSize: 20)),
          ),
        ),
        title: Text(
          notification.title,
          style: TextStyle(
            fontWeight:
                notification.isRead ? FontWeight.normal : FontWeight.w700,
            fontSize: 13,
            color: const Color(0xFF0A1628),
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(notification.message,
                style: const TextStyle(fontSize: 12, color: Color(0xFF5A6A7E)),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(
              _formatDate(notification.createdAt),
              style: const TextStyle(fontSize: 11, color: Color(0xFFB0BEC5)),
            ),
          ],
        ),
        trailing: notification.isRead
            ? null
            : Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF1677FF),
                  shape: BoxShape.circle,
                ),
              ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      ),
    );
  }

  String _typeIcon(String type) {
    switch (type) {
      case 'INVOICE_OVERDUE':
        return '⚠️';
      case 'INVOICE_PAYMENT_RECEIVED':
        return '💰';
      case 'INVOICE_CREATED':
        return '📄';
      case 'QUOTE_EXPIRING_SOON':
        return '⏰';
      case 'QUOTE_ACCEPTED':
        return '✅';
      case 'QUOTE_STATUS_CHANGED':
        return '🔄';
      default:
        return '🔔';
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'INVOICE_OVERDUE':
        return const Color(0xFFFF4D4F);
      case 'INVOICE_PAYMENT_RECEIVED':
        return const Color(0xFF52C41A);
      case 'INVOICE_CREATED':
        return const Color(0xFF1677FF);
      case 'QUOTE_EXPIRING_SOON':
        return const Color(0xFFFA8C16);
      case 'QUOTE_ACCEPTED':
        return const Color(0xFF52C41A);
      case 'QUOTE_STATUS_CHANGED':
        return const Color(0xFF722ED1);
      default:
        return const Color(0xFF722ED1);
    }
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'À l\'instant';
    if (diff.inHours < 1) return 'Il y a ${diff.inMinutes} min';
    if (diff.inDays < 1) return 'Il y a ${diff.inHours}h';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} jour(s)';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }
}
