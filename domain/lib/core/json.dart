abstract final class Json {
  static Map<String, dynamic> map(Object? value, String context) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.map((key, value) => MapEntry(key.toString(), value));
    throw FormatException('$context must be a JSON object');
  }

  static T required<T>(Map<String, dynamic> json, String key) {
    if (!json.containsKey(key) || json[key] == null) {
      throw FormatException('Missing required field: $key');
    }
    final value = json[key];
    if (value is T) return value;
    throw FormatException('$key must be $T, got ${value.runtimeType}');
  }

  static T? optional<T>(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is T) return value;
    throw FormatException('$key must be $T or null, got ${value.runtimeType}');
  }

  static DateTime dateTime(Map<String, dynamic> json, String key) => _parseDate(required<String>(json, key), key);

  static DateTime? optionalDateTime(Map<String, dynamic> json, String key) {
    final value = optional<String>(json, key);
    return value == null ? null : _parseDate(value, key);
  }

  static DateTime _parseDate(String value, String key) {
    try {
      return DateTime.parse(value).toUtc();
    } on FormatException catch (error) {
      throw FormatException('$key must be an ISO-8601 timestamp: ${error.message}', value);
    }
  }

  static List<Map<String, dynamic>> mapList(Map<String, dynamic> json, String key) {
    final values = required<List<dynamic>>(json, key);
    return [for (var index = 0; index < values.length; index++) map(values[index], '$key[$index]')];
  }

  static String dateToJson(DateTime value) => value.toUtc().toIso8601String();
}
