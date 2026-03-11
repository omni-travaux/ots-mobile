import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import 'core/config/app_config.dart';
import 'core/config/router.dart';
import 'core/theme/app_theme.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/background_poll_task.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local notifications channel setup + permission request
  await NotificationService.init();
  await NotificationService.requestPermissions();

  // Store base URL in shared_prefs so the background isolate can read it
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('base_url', AppConfig.instance.baseUrl);

  // Register background polling task (min 15 min on Android)
  await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
  await Workmanager().registerPeriodicTask(
    kPollTaskUniqueName,
    kPollTaskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );

  runApp(const ProviderScope(child: OtsApp()));
}

class OtsApp extends ConsumerWidget {
  const OtsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'OTS ERP',
      theme: AppTheme.light,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
