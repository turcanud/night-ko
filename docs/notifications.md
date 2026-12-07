[← Architecture](architecture.md) · [Back to README](../README.md)

# Notifications and Refresh

## Notifications

- Notification permission is requested on the first fight selection.
- A denied permission does not discard the server-side alert.
- Android exact alarms are used when permitted, with inexact scheduling otherwise.
- Early reminder wording identifies the card segment and does not claim an exact fight start.

## Refresh

- The app refreshes on startup, resume, and pull-to-refresh.
- It polls every 60 seconds while non-finished alerts exist, otherwise every five minutes, with non-overlapping requests and backoff after failures.
- Workmanager provides best-effort background refresh.

## Platform limitation

Scheduled early reminders work while the app is closed, but precise `fight_open_at` alerts cannot be guaranteed while closed. That requires server-driven FCM/APNS push, which the backend does not currently provide. Reinstalling can also lose the association between server alerts and the locally persisted device ID.

## See Also

- [Architecture](architecture.md) — where the notification rules live
- [Configuration](configuration.md) — backend the app polls, per flavor
- [Getting Started](getting-started.md) — tests that cover this behavior
