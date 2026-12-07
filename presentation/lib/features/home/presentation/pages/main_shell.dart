import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: _index, children: const [EventCardScreen(), AlertsScreen()]),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: (index) => setState(() => _index = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.sports_mma_outlined),
          selectedIcon: Icon(Icons.sports_mma),
          label: 'Card',
        ),
        NavigationDestination(
          icon: Icon(Icons.notifications_outlined),
          selectedIcon: Icon(Icons.notifications),
          label: 'Alerts',
        ),
      ],
    ),
  );
}
