# AGENTS.md

> Structural map of the project for AI agents and new developers. Keep it factual and update it when the structure changes significantly.

## Project Overview

Night KO is a Flutter app for Android and iOS that loads the next UFC card from the Night KO backend, saves per-device fight alerts, and sends local card-segment reminders and one-time "fight starting soon" notifications. Details: `.ai-factory/DESCRIPTION.md`.

## Tech Stack

- **Programming language:** Dart ^3.14
- **Framework:** Flutter 3.50.2 (FVM-pinned), Riverpod 3, go_router
- **Database:** none on device (`shared_preferences` cache); backend uses PostgreSQL in `../night-ko-api`
- **ORM:** none

## Project Structure

```
night-ko-mobile/
├── pubspec.yaml              # Pub workspace root (one lockfile for all packages)
├── analysis_options.yaml     # Shared strict lints, page width 120
├── Makefile                  # get / check / format / analyze / test / integration-test
├── .github/                  # CI (make check) and native build workflows
├── common/                   # API base URL (per flavor), debug-only logging
├── domain/                   # Pure Dart models, TimingState, Json helpers, notification interfaces
│   ├── lib/{alerts,core,events,fights,organizations}/
│   └── test/
├── data/                     # HTTP client, cache, device identity, local notifications, AlertCoordinator
│   ├── lib/{alerts,api,cache,device,notifications}/
│   └── test/
├── presentation/             # Flutter app (Android/iOS projects live here)
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/              # bootstrap, App lifecycle, router, theme, providers, session/alerts controllers, background refresh
│   │   ├── core/             # flavors, refresh poller, date formatting
│   │   ├── features/         # organizations, card, alerts, home (MainShell)
│   │   └── shared/widgets/   # banners, error view, reminder dialog
│   ├── test/                 # unit + widget tests, helpers/test_doubles.dart
│   ├── integration_test/     # on-device startup test against the real backend
│   ├── android/              # flavorizr flavors, manifests, Firebase configs
│   └── ios/                  # AppDelegate (workmanager), Info.plist, flavor schemes
└── .ai-factory/              # AI context: config, description, rules, architecture
```

## Key Entry Points

| File                                           | Purpose                                                                                        |
| ---------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| `presentation/lib/main.dart`                   | App entry; calls `bootstrap()`                                                                 |
| `presentation/lib/app/bootstrap.dart`          | Firebase, Crashlytics, prefs, device ID, notifications, workmanager, `ProviderScope` overrides |
| `presentation/lib/app/app.dart`                | Lifecycle observer, refresh orchestration, polling, `MaterialApp.router`                       |
| `presentation/lib/app/app_providers.dart`      | Shared Riverpod providers (API, cache, clock, coordinator, notification status)                |
| `presentation/lib/app/background_refresh.dart` | Workmanager background isolate entry point                                                     |
| `data/lib/alerts/alert_coordinator.dart`       | Single owner of notification schedule/show/cancel rules and dedup keys                         |
| `data/lib/api/night_ko_api_client.dart`        | `NightKoApi` interface and HTTP implementation                                                 |
| `common/lib/config/api_url.dart`               | Backend URL chosen per flavor at compile time                                                  |
| `presentation/lib/core/config/flavors.dart`    | `Flavor` enum and flavor-dependent settings                                                    |

## Documentation

| Document                  | Path                                   | Description                                                          |
| ------------------------- | -------------------------------------- | -------------------------------------------------------------------- |
| README                    | README.md                              | Project landing page                                                 |
| Getting Started           | docs/getting-started.md                | Setup, commands, integration test                                    |
| Configuration             | docs/configuration.md                  | Backend URLs, flavors, Firebase                                      |
| Architecture              | docs/architecture.md                   | Packages, rules, local persistence                                   |
| Notifications and Refresh | docs/notifications.md                  | Permissions, polling, platform limits                                |
| Backend spec              | ../night-ko-api/FLUTTER_KIMI_PROMPT.md | API contract, notification rules, acceptance checks (spec of record) |

## AI Context Files

| File                        | Purpose                                       |
| --------------------------- | --------------------------------------------- |
| AGENTS.md                   | This file — project structure map             |
| .ai-factory/DESCRIPTION.md  | Product, tech stack, backend, key patterns    |
| .ai-factory/ARCHITECTURE.md | Architecture decisions and dependency rules   |
| .ai-factory/rules/base.md   | Coding conventions detected from the codebase |
| .ai-factory/config.yaml     | AI Factory language, paths, and git settings  |

## Agent Rules

- Never combine shell commands with `&&`, `||`, or `;` when running git operations — execute each command as a separate call.
  - Wrong: `git checkout main && git pull`
  - Right: First `git checkout main`, then `git pull origin main`
- Use the FVM-pinned SDK (`fvm flutter`, `fvm dart`) and run `make check` before declaring work done.
- Backends are tunnels only: every flavor uses the Cloudflare production URL unless `API_BASE_URL` names another tunnel; never point the app at localhost.
- Project conventions in `.ai-factory/rules/base.md` override generic skills (e.g. no Riverpod code generation).
