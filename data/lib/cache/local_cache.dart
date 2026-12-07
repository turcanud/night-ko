import 'dart:convert';

import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/core/json.dart';
import 'package:domain/events/fight_event.dart';
import 'package:domain/organizations/organization.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class CachedValue<T> {
  const CachedValue({required this.value, required this.savedAt});

  final T value;
  final DateTime savedAt;
}

final class LocalCache {
  const LocalCache(this._preferences);

  static const _organizationKey = 'night_ko.selected_organization';
  static const _prefix = 'night_ko.cache';

  final SharedPreferences _preferences;

  String? get selectedOrganization => _preferences.getString(_organizationKey);

  Future<void> setSelectedOrganization(String? slug) =>
      slug == null ? _preferences.remove(_organizationKey) : _preferences.setString(_organizationKey, slug);

  CachedValue<List<Organization>>? readOrganizations() => _read(
    'organizations',
    (json) => [for (final item in json as List) Organization.fromJson(Json.map(item, 'organization'))],
  );

  Future<void> writeOrganizations(List<Organization> organizations, DateTime savedAt) =>
      _write('organizations', [for (final organization in organizations) organization.toJson()], savedAt);

  CachedValue<FightEvent>? readEvent() => _read('event', (json) => FightEvent.fromJson(Json.map(json, 'event')));

  Future<void> writeEvent(FightEvent event, DateTime savedAt) => _write('event', event.toJson(), savedAt);

  Future<void> clearEvent() async {
    await _preferences.remove('$_prefix.event');
    await _preferences.remove('$_prefix.event.saved_at');
  }

  CachedValue<List<FightAlert>>? readAlerts() =>
      _read('alerts', (json) => [for (final item in json as List) FightAlert.fromJson(Json.map(item, 'alert'))]);

  Future<void> writeAlerts(List<FightAlert> alerts, DateTime savedAt) =>
      _write('alerts', [for (final alert in alerts) alert.toJson()], savedAt);

  CachedValue<T>? _read<T>(String key, T Function(dynamic json) parse) {
    final raw = _preferences.getString('$_prefix.$key');
    final savedAt = _preferences.getString('$_prefix.$key.saved_at');
    if (raw == null || savedAt == null) return null;
    return CachedValue(value: parse(jsonDecode(raw)), savedAt: DateTime.parse(savedAt).toUtc());
  }

  Future<void> _write(String key, Object? value, DateTime savedAt) async {
    await _preferences.setString('$_prefix.$key', jsonEncode(value));
    await _preferences.setString('$_prefix.$key.saved_at', Json.dateToJson(savedAt));
  }
}
