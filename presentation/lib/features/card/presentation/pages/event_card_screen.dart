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
  const EventCardScreen({super.key, this.onChangeOrganization});

  final VoidCallback? onChangeOrganization;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(eventControllerProvider);
    final event = state.event;
    return Scaffold(
      appBar: AppBar(
        title: const Text('FIGHT CARD'),
        actions: [
          if (onChangeOrganization != null)
            IconButton(
              onPressed: onChangeOrganization,
              icon: const Icon(Icons.swap_horiz),
              tooltip: 'Change organization',
            ),
        ],
      ),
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

class _EventContent extends ConsumerStatefulWidget {
  const _EventContent({required this.event});

  final FightEvent event;

  @override
  ConsumerState<_EventContent> createState() => _EventContentState();
}

class _EventContentState extends ConsumerState<_EventContent> {
  final _currentKey = GlobalKey();

  FightEvent get event => widget.event;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(eventControllerProvider);
    Fight? first(bool Function(Fight) test) => event.fights.where(test).firstOrNull;
    final current =
        first((fight) => fight.timingState == TimingState.live) ??
        first((fight) => fight.timingState == TimingState.startingSoon) ??
        first((fight) => fight.isUpNext);
    final alerts = ref.watch(alertsControllerProvider);
    final groups = <List<Fight>>[];
    for (final fight in event.fights) {
      if (groups.isEmpty || groups.last.first.cardSegment != fight.cardSegment) groups.add([]);
      groups.last.add(fight);
    }
    final list = RefreshIndicator(
      onRefresh: () => ref.read(eventControllerProvider.notifier).refresh(),
      // ponytail: builds every tile (a card is ~15 fights) so the jump target always has a context;
      // switch to slivers with index-based scrolling if cards ever grow large.
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 8, 16, current == null ? 32 : 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const NotificationStatusBanner(),
            StaleBanner(stale: state.isStale, error: state.error, lastSuccessfulRefresh: state.lastSuccessfulRefresh),
            Text(event.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            _EventFact(
              icon: Icons.schedule,
              text: formatLocalDateTime(event.startTime, use24h: MediaQuery.alwaysUse24HourFormatOf(context)),
            ),
            if (event.venue != null) _EventFact(icon: Icons.stadium_outlined, text: event.venue!),
            if (event.location.isNotEmpty) _EventFact(icon: Icons.location_on_outlined, text: event.location),
            if (event.broadcasters.isNotEmpty) _EventFact(icon: Icons.live_tv, text: event.broadcasters),
            _EventFact(icon: Icons.flag_outlined, text: 'Event status: ${event.status}'),
            _EventFact(
              icon: Icons.sync,
              text:
                  'Updated ${formatLocalDateTime(event.syncedAt, use24h: MediaQuery.alwaysUse24HourFormatOf(context))}',
            ),
            if (event.liveFightId != null && event.liveRoundNumber != null)
              _EventFact(
                icon: Icons.sports_mma,
                text:
                    'Live round ${event.liveRoundNumber}${event.liveRoundElapsedTime == null ? '' : ' · ${event.liveRoundElapsedTime}'}',
              ),
            const SizedBox(height: 20),
            for (final group in groups) ...[
              _SegmentHeader(fight: group.first),
              for (final fight in group)
                if (fight == current)
                  KeyedSubtree(key: _currentKey, child: _fightTile(context, ref, fight, alerts))
                else
                  _fightTile(context, ref, fight, alerts),
            ],
            if (event.fights.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text('No fights have been announced yet.', textAlign: TextAlign.center),
              ),
          ],
        ),
      ),
    );
    if (current == null) return list;
    return Stack(
      children: [
        list,
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            onPressed: () => Scrollable.ensureVisible(
              _currentKey.currentContext!,
              alignment: 0.1,
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 400),
            ),
            icon: const Icon(Icons.arrow_downward),
            label: Text(current.timingState == TimingState.live ? 'Jump to live fight' : 'Jump to next fight'),
          ),
        ),
      ],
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

class _SegmentHeader extends StatelessWidget {
  const _SegmentHeader({required this.fight});

  final Fight fight;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            fight.segmentTba ? 'CARD TBA' : fight.cardSegment.toUpperCase(),
            style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800),
          ),
          Text(
            [
              formatLocalTime(fight.cardSegmentStartTime, use24h: MediaQuery.alwaysUse24HourFormatOf(context)),
              ?fight.cardSegmentBroadcaster,
            ].join(' · '),
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.72)),
          ),
        ],
      ),
    ),
  );
}
