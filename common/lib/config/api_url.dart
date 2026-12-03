abstract final class ApiUrl {
  static const dev = String.fromEnvironment('APP_DEV_API_BASE_URL');
  static const test = String.fromEnvironment('APP_TEST_API_BASE_URL');
  static const prod = String.fromEnvironment('APP_PROD_API_BASE_URL');

  static Uri? parse(String value) {
    if (value.isEmpty) return null;
    final uri = Uri.parse(value);
    if (!uri.isAbsolute || uri.host.isEmpty) {
      throw FormatException('API URL must be absolute', value);
    }
    return uri;
  }
}
