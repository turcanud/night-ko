import 'package:common/config/api_url.dart';
import 'package:test/test.dart';

void main() {
  test('returns null when no API URL is configured', () {
    expect(ApiUrl.parse(''), isNull);
  });

  test('parses an absolute API URL', () {
    expect(ApiUrl.parse('https://api.example.com/v1'), Uri.parse('https://api.example.com/v1'));
  });

  test('rejects a relative API URL', () {
    expect(() => ApiUrl.parse('api.example.com'), throwsFormatException);
  });
}
