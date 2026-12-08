# Night KO Mobile — Project Description

## Product

Night KO is an Android/iOS app that tells a fight fan when a UFC bout is about to start. The user picks an organization (only UFC exists), sees the next fight card grouped by card segment, turns on alerts for one or more fights, and sets an early reminder (0–180 minutes, default 15).

Three notification kinds:

- **Early card reminder** — scheduled locally at `remind_at = card_segment_start_time − reminder_minutes`. Every fight in a segment shares that start time, so the wording must never claim an exact fight start.
- **"Up next"** — shown once when the backend reports `previous_fight_over_at` (the previous bout ended; about 9 minutes before round 1). Shares the per-fight dynamic notification slot with "starting soon".
- **"Fight starting soon"** — shown once when the backend reports `fight_open_at` (walkouts have begun; observed 0.5–5.5 minutes before round 1). Must fire exactly once, surviving restarts and process death.

There are no user accounts. The device is identified by a random UUID stored locally and treated as private.

**Push:** once the backend has a Firebase key, it pushes "Up next" and "starting soon" through FCM (`pushEnabled`), and the app stops showing them locally. Without push, they are delivered only while the app or its best-effort background refresh runs.

## Spec of record

`../night-ko-api/FLUTTER_KIMI_PROMPT.md` (sibling backend repo) holds the exact API contract, timing/notification rules, required tests, and end-to-end acceptance list. Its scope fence: do not add FCM/APNS credentials, authentication, extra organizations, per-fight start-time estimates, or backend changes unless explicitly asked.

## Tech stack

- **Language:** Dart ^3.14
- **Framework:** Flutter 3.50.2, pinned via FVM (`.fvmrc`)
- **Workspace:** Pub workspace with one lockfile — `common`, `domain`, `data`, `presentation`
- **State management:** Riverpod 3 (`flutter_riverpod`), hand-written `Notifier`s, no code generation
- **Routing:** go_router (`/` and `/events/:id`)
- **HTTP:** `package:http`, 15 s timeout
- **Persistence:** `shared_preferences` (device ID, selected organization, cached responses, notification dedup keys)
- **Notifications:** `flutter_local_notifications` + `timezone` / `flutter_timezone`
- **Background work:** `workmanager` (15-minute periodic best-effort refresh)
- **Crash reporting:** Firebase Core + Crashlytics (disabled in `app_dev`)
- **Flavors:** `app_dev`, `app_test`, `app_prod` (flutter_flavorizr; bundle IDs `app.nightko[.dev|.test]`)
- **Database:** none on device; backend is FastAPI + PostgreSQL in `../night-ko-api`

## Backend

- All flavors: `https://night-ko-api.actro.md` (named Cloudflare Tunnel); `--dart-define=API_BASE_URL` overrides it with another tunnel URL.

Selected at compile time from `FLUTTER_APP_FLAVOR` in `common/lib/config/api_url.dart`, overridable with `--dart-define=API_BASE_URL=...`. Never use localhost: the app is tested on physical phones.

Endpoints: `GET /organizations`, `GET /organizations/{slug}/events/next`, `GET /events/{id}`, `GET|PUT|DELETE /devices/{device_id}/alerts[/{fight_id}]`. The backend computes `timing_state` (`scheduled`, `starting_soon`, `live`, `finished`) and syncs a single upstream UFC event every 120 s (30 s while it is live).

## Key patterns

- `AlertCoordinator` (data layer) is the only place that decides which notifications to schedule, show, or cancel.
- Controllers load from cache first (marked stale), then refresh; concurrent refreshes collapse into one in-flight future.
- Alert mutations are server-first, then cache, then coordinator reconcile. DELETE 404 counts as success.
- Polling: 30 s while the event is live and any alert is not finished, 60 s for unfinished alerts otherwise, else 5 min; exponential backoff to 15 min; never overlapping.

## Quality gates

`make check` = format check (page width 120) + `flutter analyze` (strict casts/inference/raw types) + all tests. CI runs only `make check` on pull requests and pushes to main; no native builds.

## Architecture

See `.ai-factory/ARCHITECTURE.md` for detailed architecture guidelines, dependency rules, and the gaps between current code and the target.
Pattern: Explicit Architecture (Technical Layer)
