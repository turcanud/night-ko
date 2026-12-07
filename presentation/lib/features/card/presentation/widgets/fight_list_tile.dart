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
    // Live, up next, and starting soon fights stand out while scrolling a long card.
    final urgent = fight.isUpNext || const {TimingState.startingSoon, TimingState.live}.contains(fight.timingState);
    return Card(
      shape: !urgent
          ? null
          : RoundedRectangleBorder(
              borderRadius: const BorderRadius.all(Radius.circular(16)),
              side: BorderSide(color: timingColor(context, fight), width: 1.5),
            ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TimingChip(fight: fight),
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
              [?fight.weightClass, if (fight.possibleRounds != null) '${fight.possibleRounds} rounds'].join(' · '),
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
                  label: Text(alert!.reminderLabel),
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

Color timingColor(BuildContext context, Fight fight) => switch (fight.timingState) {
  TimingState.live => Colors.redAccent,
  TimingState.startingSoon => Colors.orangeAccent,
  _ when fight.isUpNext => Colors.orangeAccent,
  TimingState.finished => Colors.greenAccent,
  _ => Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.75),
};

class TimingChip extends StatelessWidget {
  const TimingChip({super.key, required this.fight});

  final Fight fight;

  @override
  Widget build(BuildContext context) {
    final color = timingColor(context, fight);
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
