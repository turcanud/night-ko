import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/fights/fight.dart';
import 'package:material_ui/material_ui.dart';

class FightListTile extends StatelessWidget {
  const FightListTile({
    super.key,
    required this.fight,
    required this.alert,
    required this.isMutating,
    required this.onChanged,
    required this.onEditReminder,
  });

  final Fight fight;
  final FightAlert? alert;
  final bool isMutating;
  final ValueChanged<bool> onChanged;
  final VoidCallback onEditReminder;

  @override
  Widget build(BuildContext context) {
    final selected = alert != null;
    final result = fight.resultLabel;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _TimingChip(fight: fight),
                const Spacer(),
                if (isMutating)
                  const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Semantics(
                    label: '${selected ? 'Remove' : 'Add'} alert for ${fight.matchup}',
                    child: Switch(
                      value: selected,
                      onChanged: fight.timingState == TimingState.finished && !selected ? null : onChanged,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(fight.matchup, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            for (final fighter in fight.fighters)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${fighter.name}${fighter.record == null ? '' : '  ·  ${fighter.record!.display}'}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            const SizedBox(height: 6),
            Text(
              [
                ?fight.weightClass,
                if (fight.possibleRounds != null) '${fight.possibleRounds} rounds',
                ?fight.cardSegmentBroadcaster,
              ].join(' · '),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.72)),
            ),
            if (result != null && result.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                result,
                style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w600),
              ),
            ],
            if (selected) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: isMutating ? null : onEditReminder,
                  icon: const Icon(Icons.schedule),
                  label: Text('${alert!.reminderMinutes} min early'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimingChip extends StatelessWidget {
  const _TimingChip({required this.fight});

  final Fight fight;

  @override
  Widget build(BuildContext context) {
    final color = switch (fight.timingState) {
      TimingState.live => Colors.redAccent,
      TimingState.startingSoon => Colors.orangeAccent,
      _ when fight.isUpNext => Colors.orangeAccent,
      TimingState.finished => Colors.greenAccent,
      _ => Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.75),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(
        fight.timingLabel,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}
