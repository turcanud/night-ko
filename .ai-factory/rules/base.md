# Project Base Rules

> Auto-detected conventions from codebase analysis. Edit as needed.

## Naming Conventions

- Files: `snake_case.dart` (`alert_coordinator.dart`, `event_card_screen.dart`)
- Variables and functions: `lowerCamelCase`; private members prefixed with `_`
- Classes: `PascalCase`; models and services are `final class`, interfaces are `abstract interface class`, static-only holders are `abstract final class`
- Riverpod providers: `<name>Provider` top-level `final` (`alertsControllerProvider`, `apiProvider`)
- Flavor enum values keep `app_dev` / `app_test` / `app_prod` names (lint suppressed in `flavors.dart`)

## Module Structure

- Current layout below. New code follows the stricter target in `.ai-factory/ARCHITECTURE.md` (ports in `domain`, use cases in `application`, only the composition root imports `data`).
- Dependencies point inward: `presentation → data → domain`; `common` is usable by `data` and `presentation`. `domain` is pure Dart with no Flutter or package dependencies.
- `domain/lib/<area>/`: immutable models with strict `fromJson`/`toJson` via `Json` helpers, plus interfaces (`AlertNotificationService`).
- `data/lib/<area>/`: API client, cache, device identity, notifications, `AlertCoordinator`.
- `presentation/lib/app/`: composition, lifecycle, router, theme, shared controllers (session, alerts) used by more than one feature.
- `presentation/lib/features/<feature>/presentation/{pages,providers,widgets}/`: feature-first UI.
- `presentation/lib/core/` for cross-cutting helpers (refresh poller, formatting, flavors); `presentation/lib/shared/widgets/` for reusable widgets.
- Imports across packages use `package:<pkg>/<area>/<file>.dart`; within `presentation`, relative imports.

## State Management

- Use hand-written Riverpod 3 `Notifier`/`NotifierProvider` with an immutable `final class XState` and `copyWith`. Do not introduce `@riverpod` code generation, `build_runner`, or `AsyncNotifier` unless explicitly requested — this overrides the generic `flutter-riverpod-expert` skill.
- `copyWith` deliberately clears `error` unless it is passed: `error` always means the last operation's error.
- Bootstrap-only services (`SharedPreferences`, device ID, notification service) are provided by `ProviderScope` overrides; their default providers throw `StateError`.
- No mutable global service singletons. Inject a clock through `clockProvider` instead of calling `DateTime.now()` in controllers.
- After every `await` inside a `Notifier`, check `ref.mounted` before touching `state`.

## Error Handling

- The API client converts timeouts, socket, client and format errors into `ApiException(message, statusCode)` with user-readable messages; controllers catch `ApiException` only.
- JSON parsing throws `FormatException`; corrupt cache becomes an error state, never a crash.
- Notification failures never roll back server state; surface them as a message instead.
- Validate untrusted input at the boundary (`reminder_minutes` 0–180 in both the dialog and the API client).

## Control Flow

- Prefer flat, readable control flow over deeply nested conditionals. Use guard clauses, early `return`/`continue`, small named helper methods, or explicit classification logic when they make the code easier to follow. Handle edge cases and irrelevant branches early so the main path stays visible.
- Use Dart 3 `switch` expressions on records/enums for state-to-widget mapping; compare enums directly, never `.name` strings.

## Async

- Lints `unawaited_futures` and `discarded_futures` are on: wrap intentional fire-and-forget calls in `unawaited(...)`.
- All timestamps are UTC (`toUtc()` on parse and serialize); convert to local only for display.

## Logging

- Use `consoleLog` from `package:common/logging/logger.dart` (debug-only, chunked). `print` is forbidden (`avoid_print`).
- Crash reporting goes through Crashlytics only in `app_test` / `app_prod`; never log device IDs or notification contents.

## Testing

- `package:test` for pure Dart packages, `flutter_test` for `data` and `presentation`; `integration_test` for on-device runs.
- Hand-written fakes (`FakeApi`, `FakeNotifications` in `presentation/test/helpers/test_doubles.dart`), no mocking libraries. Time via `clockProvider` override and `fake_async`.
- `SharedPreferences.setMockInitialValues({})` in `setUp`; build a `ProviderContainer` with `testContainer(...)`.
- Run `make check` before declaring work done.
