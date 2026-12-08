import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:common/config/api_url.dart';
import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/core/json.dart';
import 'package:domain/events/fight_event.dart';
import 'package:domain/organizations/organization.dart';
import 'package:http/http.dart' as http;

final class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

abstract interface class NightKoApi {
  Future<List<Organization>> getOrganizations();
  Future<FightEvent> getNextEvent(String organizationSlug);
  Future<FightEvent> getEvent(int eventId);
  Future<List<FightAlert>> getAlerts(String deviceId);
  Future<FightAlert> putAlert(String deviceId, int fightId, int reminderMinutes);
  Future<void> deleteAlert(String deviceId, int fightId);

  /// `true` when the server will push for this device; `false` when it can't (503, 422). Throws on 429 and network errors.
  Future<bool> putPushToken(String deviceId, String token);
}

final class NightKoApiClient implements NightKoApi {
  NightKoApiClient({http.Client? httpClient, String baseUrl = ApiUrl.base})
    : _http = httpClient ?? http.Client(),
      _baseUrl = _validateBaseUrl(baseUrl);

  final http.Client _http;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 15);

  static String _validateBaseUrl(String value) {
    final baseUrl = value.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || !uri.isAbsolute || uri.host.isEmpty || !['http', 'https'].contains(uri.scheme)) {
      throw FormatException('API_BASE_URL must be an absolute HTTP(S) URL', value);
    }
    return baseUrl;
  }

  @override
  Future<List<Organization>> getOrganizations() async {
    final body = await _request('GET', '/organizations');
    return _parse(() => [for (final item in body as List) Organization.fromJson(Json.map(item, 'organization'))]);
  }

  @override
  Future<FightEvent> getNextEvent(String organizationSlug) async {
    final body = await _request('GET', '/organizations/$organizationSlug/events/next');
    return _parse(() => FightEvent.fromJson(Json.map(body, 'event')));
  }

  @override
  Future<FightEvent> getEvent(int eventId) async {
    final body = await _request('GET', '/events/$eventId');
    return _parse(() => FightEvent.fromJson(Json.map(body, 'event')));
  }

  @override
  Future<List<FightAlert>> getAlerts(String deviceId) async {
    final body = await _request('GET', '/devices/$deviceId/alerts');
    return _parse(() => [for (final item in body as List) FightAlert.fromJson(Json.map(item, 'alert'))]);
  }

  @override
  Future<FightAlert> putAlert(String deviceId, int fightId, int reminderMinutes) async {
    if (reminderMinutes < 0 || reminderMinutes > 180) {
      throw ArgumentError.value(reminderMinutes, 'reminderMinutes', 'Must be between 0 and 180');
    }
    final body = await _request(
      'PUT',
      '/devices/$deviceId/alerts/$fightId',
      body: {'reminder_minutes': reminderMinutes},
    );
    return _parse(() => FightAlert.fromJson(Json.map(body, 'alert')));
  }

  @override
  Future<void> deleteAlert(String deviceId, int fightId) => _request('DELETE', '/devices/$deviceId/alerts/$fightId');

  @override
  Future<bool> putPushToken(String deviceId, String token) async {
    try {
      await _request('PUT', '/devices/$deviceId/push-token', body: {'token': token});
      return true;
    } on ApiException catch (error) {
      if (error.statusCode == 503 || error.statusCode == 422) return false;
      rethrow;
    }
  }

  Future<dynamic> _request(String method, String path, {Map<String, dynamic>? body}) async {
    try {
      final request = http.Request(method, Uri.parse('$_baseUrl$path'));
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final streamed = await _http.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(streamed).timeout(_timeout);
      final success = switch (method) {
        'DELETE' => response.statusCode == 204,
        _ when path.endsWith('/push-token') => response.statusCode == 204,
        _ => response.statusCode == 200,
      };
      if (!success) throw ApiException(_errorMessage(response), statusCode: response.statusCode);
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('The Night KO server took too long to respond. Check your connection and retry.');
    } on SocketException {
      throw const ApiException('Cannot reach the Night KO server. Check your connection and retry.');
    } on http.ClientException {
      throw const ApiException('Cannot reach the Night KO server. Check your connection and retry.');
    } on FormatException catch (error) {
      throw ApiException('The server returned invalid data: ${error.message}');
    }
  }

  T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException catch (error) {
      throw ApiException('The server returned invalid data: ${error.message}');
    } on TypeError {
      throw const ApiException('The server returned an unexpected response shape.');
    }
  }

  String _errorMessage(http.Response response) {
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        final detail = body['detail'];
        if (detail is String) return detail;
        if (detail is List) {
          final messages = [
            for (final item in detail)
              if (item is Map<String, dynamic> && item['msg'] is String) item['msg'] as String,
          ];
          if (messages.isNotEmpty) return messages.join('; ');
        }
      }
    } on FormatException {
      // Fall through to the status-based message.
    }
    return 'Request failed (${response.statusCode}). Please retry.';
  }

  void close() => _http.close();
}
