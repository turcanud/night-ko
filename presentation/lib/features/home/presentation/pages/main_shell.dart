import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:domain/fights/fight.dart';

import '../../../../app/alerts_controller.dart';
import '../../../../app/session_controller.dart';
import '../../../alerts/presentation/pages/alerts_screen.dart';
import '../../../card/presentation/pages/event_card_screen.dart';
import '../../../card/presentation/providers/event_controller.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, this.eventId});

  final int? eventId;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    final eventId = widget.eventId;
    if (eventId == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(eventControllerProvider.notifier).refresh(eventId: eventId));
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(
      alertsControllerProvider.select(
        (state) => state.alerts.where((alert) => alert.fight.timingState != TimingState.finished).length,
      ),
    );
    Widget badged(IconData icon) => Badge.count(count: active, isLabelVisible: active > 0, child: Icon(icon));
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          // A deep-linked event (/events/:id) sits outside the organization flow.
          EventCardScreen(
            onChangeOrganization: widget.eventId != null
                ? null
                : () => ref.read(sessionControllerProvider.notifier).clearOrganization(),
          ),
          AlertsScreen(onBrowseCard: () => setState(() => _index = 0)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.sports_mma_outlined),
            selectedIcon: Icon(Icons.sports_mma),
            label: 'Card',
          ),
          NavigationDestination(
            icon: badged(Icons.notifications_outlined),
            selectedIcon: badged(Icons.notifications),
            label: 'Alerts',
          ),
        ],
      ),
    );
  }
}
