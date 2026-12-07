import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/session_controller.dart';
import '../../../../shared/widgets/async_error_view.dart';
import '../../../../shared/widgets/status_banners.dart';

class OrganizationsScreen extends ConsumerWidget {
  const OrganizationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('NIGHT KO')),
      body: SafeArea(
        child: switch ((state.isLoading, state.organizations.isEmpty, state.error)) {
          (true, true, _) => const Center(child: CircularProgressIndicator()),
          (false, true, final message?) => AsyncErrorView(
            title: 'Organizations unavailable',
            message: message,
            onRetry: () => ref.read(sessionControllerProvider.notifier).refresh(),
          ),
          (false, true, null) => AsyncErrorView(
            title: 'No organizations available',
            message: 'Pull to refresh or try again shortly.',
            icon: Icons.sports_mma,
            onRetry: () => ref.read(sessionControllerProvider.notifier).refresh(),
          ),
          _ => RefreshIndicator(
            onRefresh: () => ref.read(sessionControllerProvider.notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'CHOOSE YOUR FIGHT CARD',
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text('Organizations', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                StaleBanner(
                  stale: state.isStale,
                  error: state.error,
                  lastSuccessfulRefresh: state.lastSuccessfulRefresh,
                ),
                for (final organization in state.organizations)
                  Card(
                    child: Semantics(
                      button: true,
                      label: 'Open ${organization.name}',
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                          child: Text(
                            organization.slug.toUpperCase(),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                        title: Text(organization.name),
                        subtitle: const Text('Next event and fight alerts'),
                        trailing: const Icon(Icons.arrow_forward_ios),
                        onTap: () => ref.read(sessionControllerProvider.notifier).selectOrganization(organization.slug),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        },
      ),
    );
  }
}
