import 'dart:async';

import 'package:domain/fights/fight.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/flavors.dart';
import '../core/refresh/refresh_poller.dart';
import '../features/card/presentation/providers/event_controller.dart';
import 'alerts_controller.dart';
import 'app_providers.dart';
import 'app_router.dart';
import 'app_theme.dart';
import 'session_controller.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> with WidgetsBindingObserver {
  late final _router = createAppRouter();
  late final _poller = RefreshPoller(_pollLive);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(notificationStatusProvider.notifier).refresh());
      unawaited(_refreshAll(loadNext: true));
      _syncPolling();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (ref.read(sessionControllerProvider).selectedOrganization != null) _poller.resume();
      unawaited(_resume());
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _poller.pause();
    }
  }

  Future<void> _resume() async {
    try {
      await ref.read(alertNotificationServiceProvider).refreshTimeZone();
      await ref.read(alertsControllerProvider.notifier).reconcileAfterTimeZoneChange();
      await ref.read(notificationStatusProvider.notifier).refresh();
    } catch (_) {
      // Refresh still runs if a native permission or timezone API is unavailable.
    }
    await _refreshAll();
  }

  Future<void> _refreshAll({bool loadNext = false}) async {
    await ref.read(sessionControllerProvider.notifier).refresh();
    if (mounted && ref.read(sessionControllerProvider).selectedOrganization != null) {
      await _refreshLive(loadNext: loadNext);
    }
  }

  Future<void> _refreshLive({bool loadNext = false}) => Future.wait([
    ref.read(eventControllerProvider.notifier).refresh(loadNext: loadNext),
    ref.read(alertsControllerProvider.notifier).refresh(),
  ]);

  Future<void> _pollLive() async {
    await _refreshLive();
    final eventError = ref.read(eventControllerProvider).error;
    final alertsError = ref.read(alertsControllerProvider).error;
    if (eventError != null || alertsError != null) throw StateError('Refresh failed');
  }

  void _syncPolling() {
    if (!mounted) return;
    if (ref.read(sessionControllerProvider).selectedOrganization == null) {
      _poller.stop();
      return;
    }
    final hasActiveAlerts = ref
        .read(alertsControllerProvider)
        .alerts
        .any((alert) => alert.fight.timingState != TimingState.finished);
    final live = ref.read(eventControllerProvider).event?.status.toLowerCase() == 'live';
    _poller.start(hasActiveAlerts: hasActiveAlerts, live: live);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionControllerProvider, (previous, next) {
      if (previous?.selectedOrganization == next.selectedOrganization) return;
      _syncPolling();
      if (next.selectedOrganization != null) unawaited(_refreshLive(loadNext: true));
    });
    ref.listen(alertsControllerProvider, (_, _) => _syncPolling());
    ref.listen(eventControllerProvider.select((state) => state.event?.status), (_, _) => _syncPolling());
    return MaterialApp.router(
      title: F.title,
      theme: buildNightKoTheme(),
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poller.dispose();
    _router.dispose();
    super.dispose();
  }
}
