abstract final class ApiUrl {
  static const production = 'https://night-ko-api.actro.md';

  // Every flavor uses production unless API_BASE_URL overrides it with another tunnel URL.
  // Compile-time, so the Workmanager background isolate resolves the same URL as the app.
  static const base = String.fromEnvironment('API_BASE_URL', defaultValue: production);

  static Uri? parse(String value) {
    if (value.isEmpty) return null;
    final uri = Uri.parse(value);
    if (!uri.isAbsolute || uri.host.isEmpty) {
      throw FormatException('API URL must be absolute', value);
    }
    return uri;
  }
}
