import 'package:data/alerts/alert_coordinator.dart';
import 'package:data/api/night_ko_api_client.dart';
import 'package:data/cache/local_cache.dart';
import 'package:domain/alerts/alert_notification_service.dart';
import 'package:domain/alerts/notification_access.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('SharedPreferences must be provided by bootstrap'),
);

final apiProvider = Provider<NightKoApi>((ref) {
  final client = NightKoApiClient();
  ref.onDispose(client.close);
  return client;
});

final cacheProvider = Provider<LocalCache>((ref) => LocalCache(ref.watch(sharedPreferencesProvider)));

final deviceIdProvider = Provider<String>((ref) => throw StateError('Device ID must be provided by bootstrap'));

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final alertNotificationServiceProvider = Provider<AlertNotificationService>(
  (ref) => throw StateError('AlertNotificationService must be provided by bootstrap'),
);

final alertCoordinatorProvider = Provider<AlertCoordinator>(
  (ref) => AlertCoordinator(
    ref.watch(alertNotificationServiceProvider),
    ref.watch(sharedPreferencesProvider),
    clock: ref.watch(clockProvider),
  ),
);

final notificationStatusProvider = NotifierProvider<NotificationStatusController, NotificationAccess?>(
  NotificationStatusController.new,
);

class NotificationStatusController extends Notifier<NotificationAccess?> {
  @override
  NotificationAccess? build() => null;

  Future<void> refresh() async {
    state = await ref.read(alertNotificationServiceProvider).access();
  }

  Future<void> request() async {
    state = await ref.read(alertNotificationServiceProvider).requestPermissions();
  }
}
