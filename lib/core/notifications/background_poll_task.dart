import 'package:dio/dio.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

const kPollTaskName = 'notificationPoll';
const kPollTaskUniqueName = 'omni_notif_poll';

/// Top-level entry point required by workmanager (separate isolate).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, _) async {
    if (task != kPollTaskName) return true;
    try {
      const storage = FlutterSecureStorage();
      final token = await storage.read(key: 'access_token');
      if (token == null) return true; // not logged in

      final prefs = await SharedPreferences.getInstance();
      final baseUrl = prefs.getString('base_url') ?? '';
      if (baseUrl.isEmpty) return true;

      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ));

      final response = await dio.get(
        '$baseUrl/api/v1/notifications/count',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final count =
          (response.data as Map<String, dynamic>)['unreadCount'] as int;
      final lastCount = prefs.getInt('last_notif_count') ?? 0;

      if (count > lastCount) {
        final plugin = FlutterLocalNotificationsPlugin();
        await plugin.initialize(
          const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          ),
        );
        final body = count == 1
            ? '1 nouvelle notification non lue'
            : '$count nouvelles notifications non lues';
        await plugin.show(
          1,
          'OmniChantier',
          body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'omni_notifications',
              'Notifications OmniChantier',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
        );
      }

      await prefs.setInt('last_notif_count', count);
      return true;
    } catch (_) {
      return false;
    }
  });
}
