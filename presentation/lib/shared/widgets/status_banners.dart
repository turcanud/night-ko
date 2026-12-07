import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_providers.dart';
import '../../core/formatting/date_format.dart';

class NotificationStatusBanner extends ConsumerWidget {
  const NotificationStatusBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(notificationStatusProvider);
    if (access == null || access.enabled && access.exactAlarms) return const SizedBox.shrink();
    final message = !access.enabled
        ? 'Notifications are disabled. Alerts are saved, but this device will not notify you.'
        : 'Exact alarms are unavailable. Card reminders may arrive approximately.';
    return _Banner(icon: Icons.notifications_off_outlined, message: message);
  }
}

class StaleBanner extends StatelessWidget {
  const StaleBanner({super.key, required this.stale, this.error, this.lastSuccessfulRefresh});

  final bool stale;
  final String? error;
  final DateTime? lastSuccessfulRefresh;

  @override
  Widget build(BuildContext context) {
    if (!stale && error == null) return const SizedBox.shrink();
    final timestamp = lastSuccessfulRefresh == null
        ? ''
        : ' Last update: ${formatLocalDateTime(lastSuccessfulRefresh!, use24h: MediaQuery.alwaysUse24HourFormatOf(context))}.';
    return _Banner(
      icon: stale ? Icons.cloud_off : Icons.error_outline,
      message: '${error ?? 'Showing saved data; it may be out of date.'}$timestamp',
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF3A2B19),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF8C6938)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFFFCC80)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: const TextStyle(color: Color(0xFFFFE0B2), height: 1.35)),
          ),
        ],
      ),
    ),
  );
}
