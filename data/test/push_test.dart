import 'dart:convert';

import 'package:data/alerts/alert_coordinator.dart';
import 'package:data/api/night_ko_api_client.dart';
import 'package:data/notifications/local_alert_notification_service.dart';
import 'package:data/notifications/push_messaging.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  NightKoApiClient api(int status, {List<http.Request>? requests}) => NightKoApiClient(
    baseUrl: 'https://api.test',
    httpClient: MockClient((request) async {
      requests?.add(request);
      return http.Response(status == 204 ? '' : '{"detail":"x"}', status);
    }),
  );

  final offline = NightKoApiClient(
    baseUrl: 'https://api.test',
    httpClient: MockClient((_) async => throw http.ClientException('offline')),
  );

  test('putPushToken: 204 on, 503 and 422 off, 429 and network errors throw', () async {
    final requests = <http.Request>[];
    expect(await api(204, requests: requests).putPushToken('device-1', 'tok'), isTrue);
    expect(requests.single.method, 'PUT');
    expect(requests.single.url.path, '/devices/device-1/push-token');
    expect(jsonDecode(requests.single.body), {'token': 'tok'});

    expect(await api(503).putPushToken('d', 't'), isFalse);
    expect(await api(422).putPushToken('d', 't'), isFalse);
    await expectLater(api(429).putPushToken('d', 't'), throwsA(isA<ApiException>()));
    await expectLater(offline.putPushToken('d', 't'), throwsA(isA<ApiException>()));
  });

  test('registration persists pushEnabled; 429 and network errors keep the previous value', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    bool? enabled() => preferences.getBool(AlertCoordinator.pushEnabledKey);

    await registerPushToken(api(204), preferences, 'd', 't');
    expect(enabled(), isTrue);
    await registerPushToken(api(429), preferences, 'd', 't');
    expect(enabled(), isTrue);
    await registerPushToken(offline, preferences, 'd', 't');
    expect(enabled(), isTrue);
    await registerPushToken(api(503), preferences, 'd', 't');
    expect(enabled(), isFalse);
    await registerPushToken(api(204), preferences, 'd', 't');
    await registerPushToken(api(422), preferences, 'd', 't');
    expect(enabled(), isFalse);
  });

  test('a foreground push shows in the fight slot', () async {
    final plugin = _Plugin();
    await LocalAlertNotificationService(plugin: plugin).showPush(
      const RemoteMessage(
        data: {'fight_id': '13253'},
        notification: RemoteNotification(title: 'Up next', body: 'A vs B is next — the previous bout just ended.'),
      ),
    );
    expect(plugin.shown, [(startingSoonNotificationId(13253), 'Up next')]);
  });
}

final class _Plugin implements FlutterLocalNotificationsPlugin {
  final shown = <(int, String?)>[];

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async => shown.add((id, title));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
