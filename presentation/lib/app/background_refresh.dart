import 'package:data/alerts/alert_coordinator.dart';
import 'package:data/api/night_ko_api_client.dart';
import 'package:data/cache/local_cache.dart';
import 'package:data/device/device_identity_service.dart';
import 'package:data/notifications/local_alert_notification_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

const backgroundRefreshTask = 'night_ko.alert_refresh';

@pragma('vm:entry-point')
void backgroundRefreshDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final api = NightKoApiClient();
    try {
      final preferences = await SharedPreferences.getInstance();
      final deviceId = await DeviceIdentityService(preferences).getOrCreate();
      final notifications = LocalAlertNotificationService();
      await notifications.initialize();
      final alerts = await api.getAlerts(deviceId);
      await LocalCache(preferences).writeAlerts(alerts, DateTime.now().toUtc());
      await AlertCoordinator(notifications, preferences).reconcile(alerts);
      return true;
    } catch (_) {
      return false;
    } finally {
      api.close();
    }
  });
}

Future<void> configureBackgroundRefresh() async {
  final workmanager = Workmanager();
  await workmanager.initialize(backgroundRefreshDispatcher);
  await workmanager.registerPeriodicTask(
    backgroundRefreshTask,
    backgroundRefreshTask,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}
