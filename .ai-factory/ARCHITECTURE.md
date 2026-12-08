# Architecture: Explicit Architecture (Technical Layer)

## Overview

Night KO is organized around its domain: fights, events, alerts, and the timing rules that decide when a fan is notified. The domain sits at the center and knows nothing about Flutter, HTTP, `shared_preferences`, or the notification plugin. Everything else — the FastAPI backend, the on-device cache, local notifications, Workmanager, and the Flutter UI — plugs into it through interfaces (ports) that the domain declares.

The app has a single bounded context (fight alerts), so the context _is_ the workspace. Layers are Dart packages inside the existing Pub workspace, which makes the dependency rules enforceable by `pubspec.yaml`: a package cannot import what it does not depend on. This document prescribes the strict target; the "Legacy vs New Code Policy" section explains how existing code converges on it.

## Decision Rationale

- **Project type:** Android/iOS client for per-device fight alerts backed by the Night KO FastAPI service
- **Tech stack:** Dart ^3.14, Flutter 3.50.2, Riverpod 3, go_router, `http`, `shared_preferences`, `flutter_local_notifications`, `workmanager`
- **Key factor:** the hardest logic in the app — notification timing, deduplication across restarts and isolates — must be testable with no Flutter, no plugins, and no network. Ports and an isolated application layer make that the default rather than a discipline.

## Folder Structure

```
night-ko-mobile/                     # Pub workspace = the single bounded context
├── domain/                          # 1. DOMAIN — pure Dart, ZERO package dependencies
│   └── lib/
│       ├── alerts/                  #    FightAlert, NotificationAccess
│       ├── events/                  #    FightEvent
│       ├── fights/                  #    Fight, Fighter, TimingState (+ derived labels/rules)
│       ├── organizations/           #    Organization
│       ├── core/                    #    Json helpers, domain exceptions (BackendException)
│       └── ports/                   #    Interfaces only:
│           ├── night_ko_api.dart            NightKoApi
│           ├── alert_notifications.dart     AlertNotificationService
│           ├── notification_ledger.dart     NotificationLedger (dedup keys)
│           ├── local_store.dart             LocalStore (cached responses, selection)
│           └── device_identity.dart         DeviceIdentity
├── application/                     # 2. APPLICATION — use cases; depends on domain only
│   └── lib/
│       ├── alerts/                  #    ReconcileAlerts (was AlertCoordinator), SaveAlert, DeleteAlert
│       ├── events/                  #    LoadNextEvent, LoadEvent
│       └── organizations/           #    LoadOrganizations, SelectOrganization
├── data/                            # 3. INFRASTRUCTURE — outbound adapters implementing domain ports
│   └── lib/
│       ├── api/                     #    HttpNightKoApi implements NightKoApi
│       ├── cache/                   #    PrefsLocalStore implements LocalStore
│       ├── device/                  #    PrefsDeviceIdentity implements DeviceIdentity
│       └── notifications/           #    LocalAlertNotificationService, PrefsNotificationLedger
├── common/                          #    Application-wide infrastructure: API URL per flavor, debug logging
└── presentation/                    # 4. PRESENTATION + 5. COMPOSITION ROOT
    └── lib/
        ├── main.dart
        ├── app/
        │   ├── bootstrap.dart       # 5. Composition root: Firebase, plugin init, ProviderScope overrides
        │   ├── app_providers.dart   # 5. Provider wiring: binds ports → adapters, use cases → ports
        │   ├── background_refresh.dart  # 5. Second composition root (Workmanager isolate)
        │   ├── app.dart, app_router.dart, app_theme.dart, session_gate.dart
        │   └── <shared controllers>  # Notifiers used by more than one feature
        ├── core/                    #    Presentation-only helpers (flavors, refresh poller, formatting)
        ├── features/<feature>/presentation/{pages,providers,widgets}/
        └── shared/widgets/
```

## Dependency Rules

```
presentation (UI, controllers) ──► application ──► domain
       │                                             ▲
       └─ composition root only ──► data ────────────┘   (adapters implement domain ports)
common ◄── data, presentation
```

- ✅ `application` depends on `domain` only.
- ✅ `data` depends on `domain` (to implement its ports) and `common`.
- ✅ `presentation` UI and controllers depend on `application` and `domain`.
- ✅ Only the composition-root files (`app/bootstrap.dart`, `app/app_providers.dart`, `app/background_refresh.dart`) import `package:data/...`.
- ❌ `domain` must never import Flutter, `http`, `shared_preferences`, or any other package — including `common`.
- ❌ `application` must never import `data`, `presentation`, Flutter, or plugins.
- ❌ Pages, widgets, and controllers must never import `package:data/...` or call an adapter directly.
- ❌ `data` must never import `application` or `presentation`.
- ❌ Ports are never declared in `data`; an interface an outer layer implements belongs in `domain/lib/ports/`.

## Layer/Module Communication

- **Presentation → Application:** Riverpod controllers (`Notifier`s) call use-case objects obtained from providers (`ref.read(reconcileAlertsProvider)`). Controllers own UI state (loading, stale, error, mutating IDs); use cases own business decisions.
- **Application → Domain:** use cases receive ports through constructor injection and operate on immutable domain models. Time is injected as `DateTime Function() clock`.
- **Infrastructure → Domain:** adapters implement ports and translate failures into domain exceptions (`BackendException(message, statusCode)`), never leaking `http`, `SocketException`, or plugin types.
- **Composition root:** binds every port to an adapter via providers; bootstrap-only instances (`SharedPreferences`, device ID, initialized notification plugin) arrive through `ProviderScope` overrides. The Workmanager isolate builds its own graph from the same use cases and adapters.
- **Cross-isolate state:** anything both isolates read (dedup ledger, alert cache) goes through a port whose adapter re-reads storage before deciding (`reload()`), never through in-memory state.

## Key Principles

1. **Notification rules live in exactly one use case.** `ReconcileAlerts` decides schedule/show/cancel for every `TimingState`; screens, controllers, and adapters never contain timing rules.
2. **Domain purity.** Models are immutable `final class`es with strict `fromJson`; derived rules (timing labels, result labels, reminder range 0–180) live on the models. All timestamps are UTC inside the core.
3. **Ports for every side effect.** Network, storage, device identity, notifications, and the clock are injected; the application layer is tested with hand-written fakes, no plugins and no `TestWidgetsFlutterBinding`.
4. **Server is the source of truth.** Mutations go server-first, then local store, then reconciliation. Local failures to notify never roll back server state.
5. **Composition root is the only place that knows concrete types.** Swapping an adapter (for example, FCM push later) touches `data/` and `app_providers.dart` only.

## Legacy vs New Code Policy

- **New Features:** All new code MUST strictly follow the architecture defined in this document.
- **Legacy Code Modification:** Do NOT automatically refactor unrelated legacy code to fit this architecture. Touch legacy code only when necessary for bug fixes, when tasked with explicit refactoring, or when adapting it to be consumed by new features.
- **Interoperability:** When new code must call legacy code, isolate the interaction using adapters, interfaces, or facades so that legacy patterns do not pollute the new architecture.

Known gaps between the current code and this target, to close when the relevant code is next changed:

| Current                                                                                      | Target                                                                                                                           |
| -------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| `NightKoApi` and `ApiException` declared in `data/lib/api/night_ko_api_client.dart`          | `NightKoApi` in `domain/lib/ports/`, `BackendException` in `domain/lib/core/`; `data` keeps only `HttpNightKoApi`                |
| `AlertCoordinator` in `data`, using `SharedPreferences` directly                             | `ReconcileAlerts` in a new `application` package, using a `NotificationLedger` port; `PrefsNotificationLedger` adapter in `data` |
| `LocalCache` and `DeviceIdentityService` are concrete classes consumed directly              | `LocalStore` / `DeviceIdentity` ports in `domain`, adapters in `data`                                                            |
| Controllers in `presentation` call `apiProvider` / `cacheProvider` (adapters)                | Controllers call use cases from `application`                                                                                    |
| `presentation/pubspec.yaml` lists `http`, `shared_preferences`, `uuid`, notification plugins | Only the composition root needs adapter packages; drop direct plugin deps from UI code                                           |

## Code Examples

### A port in the domain and its adapter in infrastructure

```dart
// domain/lib/ports/notification_ledger.dart — pure Dart, no imports outside domain
abstract interface class NotificationLedger {
  /// Re-read storage: another isolate may have written since the last read.
  Future<void> sync();
  bool has(String key);
  Future<void> mark(String key);
  Future<void> forgetFightsExcept(Set<int> fightIds);
}
```

```dart
// data/lib/notifications/prefs_notification_ledger.dart — adapter
import 'package:domain/ports/notification_ledger.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class PrefsNotificationLedger implements NotificationLedger {
  const PrefsNotificationLedger(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<void> sync() => _preferences.reload();

  @override
  bool has(String key) => _preferences.getBool(key) ?? false;

  @override
  Future<void> mark(String key) => _preferences.setBool(key, true);

  @override
  Future<void> forgetFightsExcept(Set<int> fightIds) async {
    for (final key in _preferences.getKeys()) {
      final parts = key.split('.'); // night_ko.<scheduled|notified>.<kind>.<fightId>.<timestamp>
      if (parts.length < 4 || parts[0] != 'night_ko' || !const {'scheduled', 'notified'}.contains(parts[1])) continue;
      if (!fightIds.contains(int.tryParse(parts[3]))) await _preferences.remove(key);
    }
  }
}
```

### A use case in the application layer

```dart
// application/lib/alerts/reconcile_alerts.dart — depends on domain only
import 'package:domain/alerts/fight_alert.dart';
import 'package:domain/fights/fight.dart';
import 'package:domain/ports/alert_notifications.dart';
import 'package:domain/ports/notification_ledger.dart';

final class ReconcileAlerts {
  const ReconcileAlerts(this._notifications, this._ledger, {required DateTime Function() clock}) : _clock = clock;

  final AlertNotificationService _notifications;
  final NotificationLedger _ledger;
  final DateTime Function() _clock;

  /// [alerts] must be the device's full alert list.
  Future<void> call(List<FightAlert> alerts) async {
    await _ledger.sync();
    await _ledger.forgetFightsExcept({for (final alert in alerts) alert.fight.id});
    for (final alert in alerts) {
      switch (alert.fight.timingState) {
        case TimingState.scheduled:
          await _scheduleEarly(alert);
        case TimingState.startingSoon:
          await _notifyStartingSoon(alert);
        case TimingState.live:
          await _notifications.cancelEarly(alert.fight.id);
          await _notifications.cancelStartingSoon(alert.fight.id);
        case TimingState.finished || TimingState.unknown:
          await _notifications.cancelAll(alert.fight.id);
      }
    }
  }

  // _scheduleEarly / _notifyStartingSoon: guard clauses on clock, ledger, and permission.
}
```

### Composition root wiring and a controller that depends only on the use case

```dart
// presentation/lib/app/app_providers.dart — the only presentation file importing package:data
final notificationLedgerProvider = Provider<NotificationLedger>(
  (ref) => PrefsNotificationLedger(ref.watch(sharedPreferencesProvider)),
);

final reconcileAlertsProvider = Provider<ReconcileAlerts>(
  (ref) => ReconcileAlerts(
    ref.watch(alertNotificationServiceProvider),
    ref.watch(notificationLedgerProvider),
    clock: ref.watch(clockProvider),
  ),
);
```

```dart
// presentation/lib/app/alerts_controller.dart — imports application + domain, never data
Future<void> _reconcile(List<FightAlert> alerts) async {
  try {
    await ref.read(reconcileAlertsProvider)(alerts);
  } on Exception {
    if (ref.mounted) state = state.copyWith(error: 'Alerts loaded, but device notifications could not be updated.');
  }
}
```

## Anti-Patterns

- ❌ Timing or notification rules in a widget, controller, or adapter — they belong in `ReconcileAlerts`.
- ❌ Importing `package:data/...` from a page, widget, or feature controller.
- ❌ Declaring a port next to its implementation in `data`.
- ❌ Adapters throwing transport types (`SocketException`, `ClientException`, plugin errors) past the port boundary.
- ❌ Calling `DateTime.now()` or `SharedPreferences.getInstance()` inside domain or application code.
- ❌ Trusting in-memory state for data the Workmanager isolate also writes.
- ❌ Anemic domain: re-deriving timing labels or reminder validation outside the models.
- ❌ CQRS, event buses, or extra bounded contexts — one context, simple use cases, no ceremony.
