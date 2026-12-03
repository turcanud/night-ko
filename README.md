# Night KO – Fight Start Alarm

Flutter app for Android and iOS, organized as a Pub workspace:

- `common`: shared configuration and utilities.
- `domain`: business rules and models.
- `data`: external services and persistence.
- `presentation`: Flutter app and UI.

## Setup

Install FVM, Xcode, and the Android SDK, then run:

```sh
fvm install
make get
make check
```

## Environments

The native flavor and Dart `Flavor` select the same environment. The app defaults to `app_dev` when no native flavor is supplied.

- `app_dev`: development configuration, console logging, and a debug flavor banner. Crashlytics collection is disabled.
- `app_test`: test Firebase project and Crashlytics collection without development logging or a flavor banner.
- `app_prod`: production Firebase project and Crashlytics collection without development logging or a flavor banner.

Run an environment from `presentation`:

```sh
fvm flutter run --flavor app_dev
fvm flutter run --flavor app_test
fvm flutter run --flavor app_prod
```

The root VS Code launch configurations use dev Debug, test Profile, and prod Release, matching the existing iOS build configurations.

### Firebase

Firebase Core and Crashlytics use the existing flavor-specific native configuration files. Do not run `flutterfire configure` unless you intentionally replace that setup with generated Dart options.

- Android reads `android/app/src/app_*/google-services.json` through the Google Services Gradle plugin.
- iOS copies `ios/Runner/app_*/GoogleService-Info.plist` into the generated root plist during each build.
- Flutter framework errors, platform errors, and zoned asynchronous errors are recorded in test and prod.
- Crash reports include the flavor key. Do not add tokens, personal data, or notification contents to logs or custom keys.

Swift Package Manager is enabled for all iOS schemes. Keep it enabled when adding plugins and check plugin compatibility before removing any future CocoaPods fallback.

### API configuration

`F.apiBaseUrl` selects and validates an optional compile-time `Uri` based on the active flavor:

- `APP_DEV_API_BASE_URL`
- `APP_TEST_API_BASE_URL`
- `APP_PROD_API_BASE_URL`

For example:

```sh
fvm flutter run --flavor app_dev \
  --dart-define=APP_DEV_API_BASE_URL=https://dev-api.example.com
```

Replace the example URL with the real endpoint. Empty values return null; non-absolute values throw `FormatException` when read. API URLs remain optional until an API client requires them. These values are bundled with the app, so never use them for secrets.

## Development checks

```sh
make check          # Formatting, analysis, and all unit/widget tests.
make format         # Format Dart files.
make format-check   # Check formatting without changes.
make analyze        # Analyze the workspace with strict type checks.
make test           # Run all available workspace tests.
```

The default VS Code task runs `make check`. Gradle build caching is enabled; do not enable `org.gradle.configuration-cache` because Flutter's Android build task is incompatible with it.

### Widget previews

Reusable widgets can use the SDK's `@Preview` annotation. Start the previewer from `presentation`:

```sh
fvm flutter widget-preview start
```

Preview-only code must not depend on native `dart:io` or `dart:ffi` APIs.

### Device integration tests

With one Android device or emulator connected, run the real Firebase startup test:

```sh
make integration-test
```

Add alarm scheduling, restart, timezone, permission, and notification cases alongside their implementations. Flutter integration tests cannot interact with native system UI; add Patrol only when a test needs that capability.

## SDK upgrades

Review outdated dependencies and preview language migrations before upgrading:

```sh
fvm flutter pub outdated
fvm dart migrate --dry-run common domain data presentation
```

`dart migrate` does not expand Pub workspaces automatically. Commit or stash changes before using `--apply`; it does not check for a dirty Git tree. Use `dart fix` for ordinary fixes that do not change SDK constraints.

## CI

- `CI` runs formatting, analysis, and unit/widget tests on every push and pull request.
- `Native builds` builds all Android flavors and validates iOS flavors on pull requests and manual runs.
- FVM, Pub, and Gradle caches use the SDK, lockfile, and Gradle configuration as cache keys.
- Device integration tests remain a separate local or dedicated device-runner lane because they are slower than unit/widget tests.
