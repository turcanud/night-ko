import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

final class DeviceIdentityService {
  const DeviceIdentityService(this._preferences, {this._uuid = const Uuid()});

  static const _key = 'night_ko.device_id';

  final SharedPreferences _preferences;
  final Uuid _uuid;

  Future<String> getOrCreate() async {
    final existing = _preferences.getString(_key);
    if (existing != null && existing.isNotEmpty) return existing;
    final deviceId = _uuid.v4();
    await _preferences.setString(_key, deviceId);
    return deviceId;
  }
}
