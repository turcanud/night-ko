import 'package:domain/events/fight_event.dart';
import 'package:domain/fights/fight.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/alerts_controller.dart';
import '../../../../core/formatting/date_format.dart';
import '../../../../shared/widgets/async_error_view.dart';
import '../../../../shared/widgets/reminder_dialog.dart';
import '../../../../shared/widgets/status_banners.dart';
import '../providers/event_controller.dart';
import '../widgets/fight_list_tile.dart';

class EventCardScreen extends ConsumerWidget {
  const EventCardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(eventControllerProvider);
    final event = state.event;
    return Scaffold(
      appBar: AppBar(title: const Text('NEXT FIGHT CARD')),
      body: SafeArea(
        child: switch ((state.isLoading, event, state.isEmpty, state.error)) {
          (true, null, _, _) => const Center(child: CircularProgressIndicator()),
          (_, null, true, _) => AsyncErrorView(
            title: state.emptyMessage,
            message: 'Check back after the next event is announced.',
            icon: Icons.event_busy,
            onRetry: () => ref.read(eventControllerProvider.notifier).refresh(loadNext: true),
          ),
          (_, null, _, final message?) => AsyncErrorView(
            title: 'Fight card unavailable',
            message: message,
            onRetry: () => ref.read(eventControllerProvider.notifier).refresh(loadNext: true),
          ),
          (_, null, _, null) => AsyncErrorView(
            title: 'No fight card loaded',
            onRetry: () => ref.read(eventControllerProvider.notifier).refresh(loadNext: true),
          ),
          _ => _EventContent(event: event!),
        },
      ),
    );
  }
}

class _EventContent extends ConsumerWidget {
  const _EventContent({required this.event});

  final FightEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(eventControllerProvider);
    final alerts = ref.watch(alertsControllerProvider);
    final groups = <_FightGroup>[];
    for (final fight in event.fights) {
      if (groups.isEmpty || groups.last.name != fight.cardSegment) groups.add(_FightGroup(fight.cardSegment));
      groups.last.fights.add(fight);
    }
    return RefreshIndicator(
      onRefresh: () => ref.read(eventControllerProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const NotificationStatusBanner(),
          StaleBanner(stale: state.isStale, error: state.error, lastSuccessfulRefresh: state.lastSuccessfulRefresh),
          Text(event.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          _EventFact(icon: Icons.schedule, text: formatLocalDateTime(event.startTime)),
          if (event.venue != null) _EventFact(icon: Icons.stadium_outlined, text: event.venue!),
          if (event.location.isNotEmpty) _EventFact(icon: Icons.location_on_outlined, text: event.location),
          if (event.broadcasters.isNotEmpty) _EventFact(icon: Icons.live_tv, text: event.broadcasters),
          _EventFact(icon: Icons.flag_outlined, text: 'Event status: ${event.status}'),
          _EventFact(icon: Icons.sync, text: 'Backend sync: ${formatLocalDateTime(event.syncedAt)}'),
          if (event.liveFightId != null && event.liveRoundNumber != null)
            _EventFact(
              icon: Icons.sports_mma,
              text:
                  'Live round ${event.liveRoundNumber}${event.liveRoundElapsedTime == null ? '' : ' · ${event.liveRoundElapsedTime}'}',
            ),
          const SizedBox(height: 20),
          for (final group in groups) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                group.name.toUpperCase(),
                style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800),
              ),
            ),
            for (final fight in group.fights) _fightTile(context, ref, fight, alerts),
          ],
          if (event.fights.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Text('No fights have been announced yet.', textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }

  Widget _fightTile(BuildContext context, WidgetRef ref, Fight fight, AlertsState alertsState) {
    final alert = alertsState.alerts.where((alert) => alert.fight.id == fight.id).firstOrNull;
    return FightListTile(
      key: ValueKey('fight-${fight.id}'),
      fight: fight,
      alert: alert,
      isMutating: alertsState.mutatingFightIds.contains(fight.id),
      onChanged: (selected) async {
        final error = await ref
            .read(alertsControllerProvider.notifier)
            .saveAlert(fight, selected: selected, reminderMinutes: alert?.reminderMinutes ?? 15);
        if (context.mounted && error != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
        }
      },
      onEditReminder: () async {
        if (alert == null) return;
        final minutes = await showReminderDialog(context, alert.reminderMinutes);
        if (minutes == null || !context.mounted) return;
        final error = await ref.read(alertsControllerProvider.notifier).saveReminder(alert, minutes);
        if (context.mounted && error != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
        }
      },
    );
  }
}

class _EventFact extends StatelessWidget {
  const _EventFact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _FightGroup {
  _FightGroup(this.name);

  final String name;
  final fights = <Fight>[];
}
