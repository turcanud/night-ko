# Night KO

> Never miss the walkout: alerts for the UFC fights you care about.

Night KO is a Flutter app for Android and iOS. It loads the next UFC card from the Night KO FastAPI backend, saves alerts for multiple fights, schedules local card-segment reminders, and follows opening, live, and result updates.

## Quick Start

Install FVM, Xcode, and the Android SDK, then run from the repository root:

```sh
fvm install
make get
make check
```

## Key Features

- **Next card at a glance** — the upcoming UFC event grouped by card segment, with records, weight classes, and broadcasters; moves to the following card once an event is final
- **Alerts for several fights** — one switch per fight, stored per device on the backend
- **Early card reminders** — 0–180 minutes before the card segment, scheduled locally
- **"Up next" and "Fight starting soon"** — pushed by the server when the bout before ends and when walkouts begin, even with the app closed; never repeated
- **Live and results** — live round info and outcomes as the card progresses
- **Works offline** — cached data with a stale indicator when the backend is unreachable

## Example

```sh
make dev                    # run the dev flavor on a connected device
make dev FLAVOR=app_prod    # same, against the production backend
```

---

## Documentation

| Guide | Description |
|-------|-------------|
| [Getting Started](docs/getting-started.md) | Setup, commands, and the device integration test |
| [Configuration](docs/configuration.md) | Backend URLs, flavors, and Firebase |
| [Architecture](docs/architecture.md) | Workspace packages, rules, and local persistence |
| [Notifications and Refresh](docs/notifications.md) | Permissions, polling, and platform limits |
