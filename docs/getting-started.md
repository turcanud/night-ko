[Back to README](../README.md) · [Configuration →](configuration.md)

# Getting Started

## Prerequisites

- [FVM](https://fvm.app) — pins Flutter 3.50.2 from `.fvmrc`
- Xcode (iOS builds)
- Android SDK (Android builds)

## Setup and checks

Install FVM, Xcode, and the Android SDK, then run from the repository root:

```sh
fvm install
make get
make check
```

`make check` runs formatting check, static analysis, and all unit and widget tests — the same gate CI runs on every push.

## Run the app

```sh
make dev                      # app_dev flavor on a connected device
make dev FLAVOR=app_prod      # any flavor: app_dev | app_test | app_prod
```

No backend flags are needed; each flavor has a built-in backend URL. See [Configuration](configuration.md).

## Useful commands

```sh
make                # List all targets
make dev            # Run on a connected device (FLAVOR=app_dev by default)
make format         # Format all Dart source
make format-check   # Check formatting without changing files
make analyze        # Analyze the workspace
make test           # Run all unit and widget tests
```

## Device integration test

With one device or emulator connected, run from the repository root:

```sh
make integration-test
```

Or select a device explicitly from `presentation`:

```sh
fvm flutter test integration_test --flavor app_dev -d <device-id>
```

The integration test clears the development app's local preferences, exercises real Firebase startup, loads UFC through the configured backend, opens the card, and verifies that fight tiles render. Unit and widget tests use fake notification services and clocks; they do not depend on native notification delivery.

## See Also

- [Configuration](configuration.md) — backend URLs, flavors, Firebase
- [Architecture](architecture.md) — workspace packages and dependency rules
- [Notifications and Refresh](notifications.md) — what the app does after you select a fight
