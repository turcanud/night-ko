import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/fights/fight.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/alerts_controller.dart';
import '../../../../core/formatting/date_format.dart';
import '../../../../shared/widgets/async_error_view.dart';
import '../../../../shared/widgets/reminder_dialog.dart';
import '../../../../shared/widgets/status_banners.dart';

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(alertsControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('MY ALERTS')),
      body: SafeArea(
        child: switch ((state.isLoading, state.alerts.isEmpty, state.error)) {
          (true, true, _) => const Center(child: CircularProgressIndicator()),
          (false, true, final message?) => AsyncErrorView(
            title: 'Alerts unavailable',
            message: message,
            onRetry: () => ref.read(alertsControllerProvider.notifier).refresh(),
          ),
          (false, true, null) => AsyncErrorView(
            title: 'No fight alerts yet',
            message: 'Select one or more fights from the Card tab.',
            icon: Icons.notifications_none,
            onRetry: () => ref.read(alertsControllerProvider.notifier).refresh(),
          ),
          _ => RefreshIndicator(
            onRefresh: () => ref.read(alertsControllerProvider.notifier).refresh(),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: state.alerts.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) return const NotificationStatusBanner();
                if (index == 1) {
                  return StaleBanner(
                    stale: state.isStale,
                    error: state.error,
                    lastSuccessfulRefresh: state.lastSuccessfulRefresh,
                  );
                }
                return _AlertTile(
                  alert: state.alerts[index - 2],
                  mutating: state.mutatingFightIds.contains(state.alerts[index - 2].fight.id),
                );
              },
            ),
          ),
        },
      ),
    );
  }
}

class _AlertTile extends ConsumerWidget {
  const _AlertTile({required this.alert, required this.mutating});

  final FightAlert alert;
  final bool mutating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fight = alert.fight;
    final result = fight.resultLabel;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(fight.matchup, style: Theme.of(context).textTheme.titleMedium)),
                if (mutating)
                  const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Semantics(
                    button: true,
                    label: 'Delete alert for ${fight.matchup}',
                    child: IconButton(
                      onPressed: () => _confirmDelete(context, ref),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Delete alert',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${fight.timingLabel} · ${fight.cardSegment}'),
            Text('Card reminder: ${formatLocalDateTime(alert.remindAt)}'),
            Text('${alert.reminderMinutes} minutes before the card segment'),
            if (fight.startedAt != null && fight.timingState == TimingState.live)
              Text('Started: ${formatLocalDateTime(fight.startedAt!)}'),
            if (result != null && result.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                result,
                style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: mutating ? null : () => _edit(context, ref),
              icon: const Icon(Icons.edit_notifications_outlined),
              label: const Text('Edit reminder'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final minutes = await showReminderDialog(context, alert.reminderMinutes);
    if (minutes == null || !context.mounted) return;
    final error = await ref.read(alertsControllerProvider.notifier).saveReminder(alert, minutes);
    if (context.mounted && error != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete fight alert?'),
        content: Text('Remove ${alert.fight.matchup} and its pending notifications?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await ref.read(alertsControllerProvider.notifier).saveAlert(alert.fight, selected: false);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error ?? 'Alert and pending notifications removed.')));
    }
  }
}
