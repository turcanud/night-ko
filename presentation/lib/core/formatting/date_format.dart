import 'package:intl/intl.dart';

String formatLocalDateTime(DateTime value, {Duration? fixedOffset}) {
  final displayValue = fixedOffset == null ? value.toLocal() : value.toUtc().add(fixedOffset);
  return DateFormat('EEE, MMM d, y · HH:mm').format(displayValue);
}

String formatLocalTime(DateTime value) => DateFormat('HH:mm').format(value.toLocal());
