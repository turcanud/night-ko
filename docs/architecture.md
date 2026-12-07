[← Configuration](configuration.md) · [Back to README](../README.md) · [Notifications and Refresh →](notifications.md)

# Architecture

## Workspace packages

The Pub workspace keeps dependencies pointed inward:

| Package | Contents |
|---------|----------|
| `common` | Compile-time API configuration and debug logging |
| `domain` | Strict immutable JSON models, timing states, and notification contracts |
| `data` | The HTTP API client, persistent device identity, caches, local notifications, and `AlertCoordinator` |
| `presentation` | Riverpod state, lifecycle/refresh orchestration, screens, and native app wiring |

```text
domain/lib/
├── alerts/                      # Alert model and notification contracts
├── events/                      # Event model
├── fights/                      # Fight, fighter, and timing models
└── organizations/
data/lib/
├── alerts/alert_coordinator.dart
├── api/night_ko_api_client.dart
├── cache/local_cache.dart
├── device/device_identity_service.dart
└── notifications/
presentation/lib/
├── app/                         # Composition, lifecycle, routes, and controllers
├── core/refresh/                # Single non-overlapping refresh poller
└── features/
    ├── organizations/
    ├── card/
    ├── alerts/
    └── home/
```

## Key rules

- `AlertCoordinator` is the only component that decides which timing notifications to send. Screens do not contain notification rules.
- Riverpod supplies shared dependencies; there are no mutable global service singletons.

## Local persistence

The device UUID, selected organization, last successful responses, refresh timestamps, and notification deduplication keys persist in `SharedPreferences`. Cached content is marked stale when a refresh fails.

## Target architecture for new code

New code follows the stricter target in [.ai-factory/ARCHITECTURE.md](../.ai-factory/ARCHITECTURE.md): ports in `domain`, use cases in an `application` package, and only the composition root importing `data`.

## See Also

- [Notifications and Refresh](notifications.md) — the behavior `AlertCoordinator` and the refresh poller implement
- [Configuration](configuration.md) — how the backend URL is compiled in per flavor
