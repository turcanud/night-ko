import 'dart:async';

import 'package:data/alerts/alert_coordinator.dart';
import 'package:data/api/night_ko_api_client.dart';
import 'package:data/cache/local_cache.dart';
import 'package:data/notifications/push_messaging.dart';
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

final pushTokensProvider = Provider<Stream<String> Function()>((ref) => pushTokens);

class NotificationStatusController extends Notifier<NotificationAccess?> {
  StreamSubscription<String>? _pushTokens;

  @override
  NotificationAccess? build() {
    ref.onDispose(() => _pushTokens?.cancel());
    return null;
  }

  Future<void> refresh() async {
    state = await ref.read(alertNotificationServiceProvider).access();
    _registerPush();
  }

  Future<void> request() async {
    state = await ref.read(alertNotificationServiceProvider).requestPermissions();
    _registerPush();
  }

  /// Once permission is granted: register the FCM token on this start and on every token refresh.
  void _registerPush() {
    if (_pushTokens != null || state?.enabled != true) return;
    _pushTokens = ref
        .read(pushTokensProvider)()
        .listen(
          (token) => registerPushToken(
            ref.read(apiProvider),
            ref.read(sharedPreferencesProvider),
            ref.read(deviceIdProvider),
            token,
          ),
        );
  }
}
