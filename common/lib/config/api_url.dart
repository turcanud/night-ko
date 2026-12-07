abstract final class ApiUrl {
  static const production = 'https://pushed-cartoon-highland-archives.trycloudflare.com';
  static const development = 'https://sequential-multifaceted-darien.ngrok-free.dev';

  // Compile-time, so the Workmanager background isolate resolves the same URL as the app.
  static const base = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: String.fromEnvironment('FLUTTER_APP_FLAVOR') == 'app_prod' ? production : development,
  );

  static Uri? parse(String value) {
    if (value.isEmpty) return null;
    final uri = Uri.parse(value);
    if (!uri.isAbsolute || uri.host.isEmpty) {
      throw FormatException('API URL must be absolute', value);
    }
    return uri;
  }
}
