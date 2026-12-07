[← Getting Started](getting-started.md) · [Back to README](../README.md) · [Architecture →](architecture.md)

# Configuration

## Backend URL

The app talks only to the Night KO backend. `API_BASE_URL` is chosen at compile time from the flavor:

| Flavor | Backend |
|--------|---------|
| `app_prod` | `https://night-ko-api.actro.md` (named Cloudflare Tunnel, stable) |
| `app_dev`, `app_test` | `https://sequential-multifaceted-darien.ngrok-free.dev` (development tunnel; works only while the developer's Mac runs ngrok) |

Both work on simulators, emulators, and physical devices with no extra flags:

```sh
cd presentation && fvm flutter run --flavor app_dev
```

Override it with `--dart-define=API_BASE_URL=<url>`; the client strips a trailing slash. The value is compiled into the app and must not contain secrets. Production must use HTTPS.

The selection lives in `common/lib/config/api_url.dart`. Because it is a compile-time constant, the Workmanager background isolate resolves the same URL as the app.

## Which event is shown

By default the app shows the organization's next event (`GET /organizations/{slug}/events/next`). When that event turns `Final`, the next refresh moves to the following card on its own, without a restart. If there is no later card yet (`404 No upcoming event`), the finished card stays on screen.

To open a particular event, such as finished event 1352, add:

```sh
--route=/events/1352
```

An event opened by ID stays put, even after it is `Final`.

## Flavors

The native flavor and Dart `Flavor` select the same environment. The app defaults to `app_dev` when no native flavor is supplied.

| Flavor | Logging | Firebase / Crashlytics |
|--------|---------|------------------------|
| `app_dev` | Development logging | Crashlytics collection disabled |
| `app_test` | — | Test Firebase project and Crashlytics collection |
| `app_prod` | — | Production Firebase project and Crashlytics collection |

## Firebase

Firebase uses the existing flavor-specific Android `google-services.json` and iOS `GoogleService-Info.plist` files. Do not run `flutterfire configure` unless intentionally replacing that setup. Crash reports include only the flavor key, not device IDs or notification contents.

## See Also

- [Getting Started](getting-started.md) — setup, run, and test commands
- [Notifications and Refresh](notifications.md) — polling, permissions, and platform limits
