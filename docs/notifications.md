[← Architecture](architecture.md) · [Back to README](../README.md)

# Notifications and Refresh

## Notifications

- Notification permission is requested on the first fight selection.
- A denied permission does not discard the server-side alert.
- Android exact alarms are used when permitted, with inexact scheduling otherwise.
- Early reminder wording identifies the card segment and does not claim an exact fight start.

## The three signals

Bouts run from the highest `fight_order` down to `1` (the main event). Lead times below were observed live on event 1352 (2026-12-05).

| Signal | Trigger | Warning before round 1 |
|--------|---------|------------------------|
| Early card reminder | Scheduled at `remind_at` (card segment start − 0–180 min) | Depends on the segment; not tied to a specific bout |
| **Up next** | Previous bout's `fight_over_at` arrives as this fight's `previous_fight_over_at` | About 9 min |
| **Fight starting soon** | `fight_open_at` (walkouts begin) | 0.5–5.5 min |

- Up next and starting soon are each shown at most once per milestone value; the dedup key survives restarts.
- When up next or starting soon applies, the pending early reminder is cancelled.
- Segment start times can move on fight day, so `remind_at` and the scheduled early reminder can change between refreshes.

## TBA segments

Cards weeks out have no segments yet. The backend sends `card_segment: "TBA"` with the event start as the segment start, so an early reminder counts back from the event start. The app shows these bouts under **CARD TBA** and words their reminders as "before event start".

When UFC assigns the segment (or shifts a segment time on fight day), a refresh brings a new `remind_at`. The early reminder is rescheduled once under the same notification ID, so no reminder is left at the old time.

## Push and local signals

| Signal | Delivered by |
|--------|--------------|
| Early card reminder | Always a local scheduled notification |
| Up next, Fight starting soon | Firebase Cloud Messaging push when `pushEnabled` is on; otherwise local, as below |

- Once notification permission is granted, the app sends its FCM token to `PUT /devices/{device_id}/push-token` on every start and on every token refresh.
- The response sets `pushEnabled` in `SharedPreferences`: `204` turns it on, `503` (server has no Firebase key) or `422` turns it off, and `429` or a network error keeps the previous value. The Workmanager isolate reads the same value.
- With `pushEnabled` on, `AlertCoordinator` does not show Up next or Starting soon itself. It still cancels the early reminder when they apply, clears the slot on `live`/`finished`, and records the dedup keys, so opening the app after a push never repeats it. With it off, everything works as described below.
- **Foreground:** on Android, FCM does not display a push while the app is open, so the app shows it under the fight's dynamic slot ID on `night_ko.fight_alerts`. On iOS, the push is presented directly; no local copy is made.
- Pushes use the `night_ko.fight_alerts` channel, which the app creates at startup, and the tag/collapse ID `fight-<id>`, so Starting soon replaces Up next.

## Shared dynamic slot

Up next and starting soon use the same notification ID per fight. A later starting-soon notification replaces up next in place, and `live` or `finished` clears the slot. An unknown future timing state keeps any scheduled early reminder and sends nothing new.

## Vanished alerts

The backend deletes scratched bouts together with their alerts. On the next refresh — foreground or background — any fight missing from the alert list has its pending notifications cancelled and its dedup keys removed.

## Refresh

- The app refreshes on startup, resume, and pull-to-refresh.
- It polls every 30 seconds while the open event is `Live` and non-finished alerts exist (matching the backend's 30 s live sync), every 60 seconds otherwise while non-finished alerts exist, and every five minutes when none do. Requests never overlap and back off after failures.
- Workmanager provides best-effort background refresh.

## Platform limitation

Scheduled early reminders work while the app is closed. Up next and Starting soon reach a closed app only through push, so they need the server's Firebase key (and, on iOS, the APNs key; see [Configuration](configuration.md#push-notifications)). Without push they arrive only while the app or its best-effort background refresh runs. Reinstalling can also lose the association between server alerts and the locally persisted device ID.

## See Also

- [Architecture](architecture.md) — where the notification rules live
- [Configuration](configuration.md) — backend the app polls, per flavor
- [Getting Started](getting-started.md) — tests that cover this behavior
