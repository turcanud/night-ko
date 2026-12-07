import 'package:intl/intl.dart';

/// [use24h]: pass `MediaQuery.alwaysUse24HourFormatOf(context)` so times follow the device setting.
String formatLocalDateTime(DateTime value, {bool use24h = true, Duration? fixedOffset}) {
  final displayValue = fixedOffset == null ? value.toLocal() : value.toUtc().add(fixedOffset);
  return DateFormat('EEE, MMM d, y · ${_time(use24h)}').format(displayValue);
}

String formatLocalTime(DateTime value, {bool use24h = true}) => DateFormat(_time(use24h)).format(value.toLocal());

String _time(bool use24h) => use24h ? 'HH:mm' : 'h:mm a';
