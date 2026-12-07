import 'package:flutter_test/flutter_test.dart';
import 'package:presentation/core/formatting/date_format.dart';

void main() {
  test('parses UTC and formats display in a fixed local offset', () {
    final utc = DateTime.parse('2026-12-05T18:00:00Z').toUtc();
    expect(utc.isUtc, isTrue);
    expect(formatLocalDateTime(utc, fixedOffset: const Duration(hours: -5)), 'Sat, Dec 5, 2026 · 13:00');
    expect(
      formatLocalDateTime(utc, use24h: false, fixedOffset: const Duration(hours: -5)),
      'Sat, Dec 5, 2026 · 1:00 PM',
    );
  });
}
