import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/home/presentation/pages/main_shell.dart';
import '../features/organizations/presentation/pages/organizations_screen.dart';
import 'session_controller.dart';

class SessionGate extends ConsumerWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedOrganization = ref.watch(sessionControllerProvider.select((state) => state.selectedOrganization));
    return selectedOrganization == null ? const OrganizationsScreen() : const MainShell();
  }
}
