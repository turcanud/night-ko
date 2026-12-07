import 'package:material_ui/material_ui.dart';

class AsyncErrorView extends StatelessWidget {
  const AsyncErrorView({
    super.key,
    required this.title,
    this.message,
    required this.onRetry,
    this.icon = Icons.cloud_off,
    this.actionLabel = 'Retry',
    this.actionIcon = Icons.refresh,
  });

  final String title;
  final String? message;
  final VoidCallback onRetry;
  final IconData icon;
  final String actionLabel;
  final IconData actionIcon;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 20),
          Text(title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(message!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onRetry,
            icon: Icon(actionIcon),
            label: Text(actionLabel),
            style: FilledButton.styleFrom(minimumSize: const Size(140, 52)),
          ),
        ],
      ),
    ),
  );
}
