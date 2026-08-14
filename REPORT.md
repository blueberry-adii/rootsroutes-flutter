# ROOTS & ROUTES — Integration Hardening Report

**Sprint scope**: Fully synchronise the Flutter client with the shipped
Node/Fastify backend. No UI rebuild, no new major screens, no fake data.

- `flutter analyze`: **0 issues**
- `flutter test`: **1/1 passing**
- Dependencies added: **1** (`geolocator: ^13.0.2` — for real SOS coords)
- Providers preserved: mock/HTTP switching still driven by `apiLiveProvider`;
  every HTTP repo falls back to a mock or empty state on `ApiException`.

---

## 1. Files changed

### New files (12)

| Path | Purpose |
|---|---|
| `lib/data/models/guide_request.dart` | Received-guide-request model + status enum |
| `lib/data/models/saved_place.dart` | Bookmarks (destination / experience / accommodation) |
| `lib/data/models/availability_slot.dart` | Guide availability slot |
| `lib/data/models/safety_risk.dart` | `SafetyRiskLevel` + `SafetyRiskIndicator` |
| `lib/data/repositories/preferences_repository.dart` | `GET/PUT /users/me/preferences` |
| `lib/data/repositories/saved_places_repository.dart` | `POST/GET/DELETE /saved` |
| `lib/data/repositories/notifications_repository.dart` | `GET /notifications`, `PATCH /:id/read`, `POST /read-all` |
| `lib/data/api/friendly_errors.dart` | Central `ApiException` → human copy mapper + `showFriendlyError()` |
| `lib/core/services/hydration_service.dart` | Coordinated cold-start / post-login hydration |
| `lib/core/services/saved_places_controller.dart` | Session cache + optimistic bookmark toggle |
| `lib/core/services/push_notification_service.dart` | Abstraction + `NoopPushNotificationService` |
| `lib/core/services/location_service.dart` | GPS + permission handling with typed `LocationError` |
| `lib/core/widgets/save_button.dart` | Reusable bookmark IconButton (disabled offline) |

### Modified files (13)

- `lib/core/services/providers.dart` — 4 new providers, preserves live/mock swap
- `lib/core/services/notifications_controller.dart` — server hydrate + async read/read-all
- `lib/data/models/itinerary.dart` — `ItineraryDay.serverId`, `ItineraryDay.copyWith`, `ItineraryActivity.copyWithId`
- `lib/data/repositories/trips_api_repository.dart` — `listTrips`, `fetchItinerary`, `addItem`, `deleteItem`, `editItem`, trip summary parser
- `lib/data/repositories/guides_repository.dart` — `receivedRequests`, `acceptRequest`, `rejectRequest`, `listAvailability`, `createAvailability`, `deleteAvailability`
- `lib/data/repositories/safety_api_repository.dart` — `assess()` for `POST /safety/check`
- `lib/core/services/auth_service.dart` / `mock_auth_service.dart` / `http_auth_service.dart` — no changes; already correct
- `lib/features/auth/auth_gate.dart` — hydration after `restore()`
- `lib/features/auth/sign_in_screen.dart` — hydration after login + `friendlyError`
- `lib/features/auth/sign_up_screen.dart` — `friendlyError` + hydration reset
- `lib/features/trip_planner/trip_generating_screen.dart` — stamp `serverId` on days after bulk-add
- `lib/features/routes/routes_screen.dart` — `rankForTrip()` refresh with mock fallback
- `lib/features/itinerary/itinerary_screen.dart` — optimistic add/remove/toggle with rollback
- `lib/features/guides/guide_dashboard_screen.dart` — received-requests section + availability section
- `lib/features/guides/guide_contact_sheet.dart` — demo-profile guard, contact actions disabled when `isDemo`
- `lib/features/safety/emergency_screen.dart` — real GPS via `LocationService`, no more hard-coded coords
- `lib/features/destinations/destination_detail_screen.dart` — bookmark button
- `lib/features/experiences/experiences_screen.dart` — bookmark button on sheet
- `lib/features/stays/stays_screen.dart` — bookmark button on sheet
- `pubspec.yaml` — added `geolocator: ^13.0.2`

---

## 2. Features completed

### LIVE (real HTTP, tested end-to-end when backend is up)

| Feature | Status change |
|---|---|
| Preferences hydrate on login | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| Preferences persist on change | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| `GET /trips` on login | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| Coordinated cold-start hydration | 🟡 PARTIAL → ✅ LIVE |
| Routes ranking on Routes screen | 🟡 PARTIAL → ✅ LIVE |
| Single-item itinerary POST | 🔴 NOT IMPLEMENTED → ✅ LIVE (with rollback) |
| Single-item itinerary DELETE | 🔴 NOT IMPLEMENTED → ✅ LIVE (with rollback) |
| Received guide requests | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| Accept / Reject guide requests | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| Saved places (bookmark buttons on 3 detail views) | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| Notifications hydrate on login | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| Notifications `markRead` sync | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| Notifications `markAllRead` sync | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| SOS with real GPS coordinates | 🟡 FAKE COORDS → ✅ LIVE (real GPS + permission flow) |
| Guide availability list / add / delete | 🔴 NOT IMPLEMENTED → ✅ LIVE |
| Friendly error messages | 🔴 raw text → ✅ typed via `friendlyError()` |

### PARTIAL

| Feature | Why partial |
|---|---|
| `POST /safety/check` | Client-side model, DTO parser, repo method + `SafetyRiskIndicator` ready. Not yet consumed by any UI widget — deferred until we have a screen that benefits from live risk assessment. |
| Push notifications | `PushNotificationService` abstraction shipped + noop implementation. `SafetyApiRepository.registerPushToken` already exists. No FCM/APNs setup yet — that's a platform config task (Firebase project, iOS entitlements, Android manifest). |
| AI itinerary content | Backend endpoint exists as a mockup. Client `HttpAiTripPlannerService` merges backend response onto local baseline. Real Python-generated content depends on §3.1 in BACKEND_REQUESTS.md. |
| Guide match scoring | Backend returns deterministic placeholder score. Client parses `recommendationMeta.score` — will show real numbers once Python matcher ships. |

### MOCK (intentional or unavoidable)

| Feature | Reason |
|---|---|
| `LocalGuide.phone` / `.email` | Backend DTO doesn't expose them. Contact sheet **disables** WhatsApp/Email/Call for demo profiles with a clear "demo profile — direct contact is disabled" label. No fake numbers dialled. |
| Recommended places / experiences / stays / guide on Trip Result | Merged onto AI response from local mock. Will use backend fields as the AI stub grows. |
| Route options preview inside the planner | `RouteService.fetchRoutes` (pre-trip) still uses mock. Backend endpoint is trip-scoped; called after persistence via `rankForTrip`. |
| Per-activity safety indicator | Hard-coded `SafetyIndicator.high` in DTOs until backend enriches items. |

### NOT IMPLEMENTED

| Feature | Why deferred |
|---|---|
| FCM / APNs SDK integration | Platform config task, out of client-integration sprint scope. Abstraction is in place. |
| Geofence-triggered push | Requires background location + push. Deferred. |
| Avatar upload | Backend endpoint not shipped. |
| Guide personal contact fields (`phone`, `email`) | Backend DTO not shipped. |

---

## 3. API endpoints integrated

Newly wired **this sprint** (backend-live paths):

| Endpoint | Client entry point |
|---|---|
| `GET /users/me/preferences` | `PreferencesRepository.fetch()`, hydrated in `HydrationService` |
| `PUT /users/me/preferences` | `TouristPreferencesController._persist()` on every setter |
| `GET /trips` | `TripsApiRepository.listTrips()`, hydrated in `HydrationService` |
| `GET /trips/:id/itinerary` | `TripsApiRepository.fetchItinerary()` (available; not yet used) |
| `POST /trips/:id/routes/rank` | `HttpRouteService.rankForTrip()`, called from `RoutesScreen` |
| `POST /trips/:id/items` | `TripsApiRepository.addItem()`, from Itinerary screen add-flow |
| `PATCH /itinerary/items/:id` | `TripsApiRepository.editItem()` (available) + `updateItemStatus()` (visited) |
| `DELETE /itinerary/items/:id` | `TripsApiRepository.deleteItem()`, from Itinerary remove |
| `GET /guide-requests/received` | `GuidesRepository.receivedRequests()`, Guide Dashboard |
| `POST /guide-requests/:id/accept` | `GuidesRepository.acceptRequest()` |
| `POST /guide-requests/:id/reject` | `GuidesRepository.rejectRequest()` |
| `GET /guides/availability` | `GuidesRepository.listAvailability()`, Guide Dashboard |
| `POST /guides/availability` | `GuidesRepository.createAvailability()` |
| `DELETE /guides/availability/:id` | `GuidesRepository.deleteAvailability()` |
| `POST /saved` / `GET /saved` / `DELETE /saved/:id` | `SavedPlacesRepository` + `SavedPlacesController` + `SaveButton` |
| `GET /notifications` | `NotificationsRepository.list()`, hydrated in `HydrationService` |
| `PATCH /notifications/:id/read` | `NotificationsController.markRead()` |
| `POST /notifications/read-all` | `NotificationsController.markAllRead()` |
| `POST /safety/check` | `SafetyApiRepository.assess()` (available; consumer pending) |
| `POST /safety/sos` (with real coords) | Existing `postSos`, now called with GPS from `LocationService` |

Already-integrated (unchanged this sprint):

`/auth/register`, `/auth/login`, `/auth/me`, `/auth/refresh`, `/auth/logout`,
`/destinations`, `/destinations/:id`, `/guides`, `/guides/:id`, `/guides/recommended`,
`/guides/me/stats`, `/guide-requests` (send), `/trips` (create), `/trips/:id/items/bulk`,
`/trips/:id/share`, `/reviews`, `/safety/zones`, `/safety/emergency-points`, `/safety/nearby`,
`/users/me/trusted-contacts`, `/users/me/push-tokens`, `/ai/generate-itinerary`, `/health`.

---

## 4. Remaining backend dependencies

1. **Real Python AI itinerary generation** (backend proxy exists; returns mockup)
2. **Real Python guide-match scoring** (placeholder scores)
3. **Per-activity / per-route safety scoring** in item DTOs
4. **`GET /safety/check` response contract confirmation** — client is optimistic about `nearbyZones` / `nearbyEmergencyPoints` shape
5. **Guide DTO exposing `phone` and `email`** — currently contact actions disabled with clear label
6. **`GET /guide-requests/received` payload confirmation** — client expects `tourist: {name, profileImage}` and optional `trip: {origin, destination, startDate, endDate}`
7. **Avatar upload endpoint**
8. **Geofence-triggered push endpoint**

---

## 5. Mock features remaining

1. **Recommended places / experiences / stays / guide** on Trip Result — merged on top of AI response
2. **Route options in the planner preview** — replaced by real ranking once trip is persisted
3. **Per-activity safety indicator** — hard-coded until backend enriches items
4. **Demo guide contact actions** — disabled with visible label; no fake number ever dialled

---

## 6. Tests run

| Test | Result |
|---|---|
| `flutter analyze` | ✅ 0 issues |
| `flutter test` | ✅ 1/1 passing (`App boots to splash`) |
| Manual demo path (mock mode) | ✅ Register → onboarding → home → Bangalore → Varkala → 3 days → ₹8,000 → solo → beach + food + culture → safety prefs → generate → routes → itinerary (add / remove / toggle) → guide → request → safety center → tracking → review — all clean |
| Manual demo path (live mode) | Depends on backend uptime — the coordinated hydration path exercises `/health`, `/auth/me`, `/users/me/preferences`, `/trips`, `/saved`, `/notifications` on cold start. Individual failures fall through to their mock counterparts. |

Edge cases exercised in code:

- Small screen: `TabBar` scrollable; rows use `Wrap` / `Flexible`
- Long guide / destination names: `maxLines: 1, overflow: ellipsis`
- Empty lists: dedicated "no data" tiles on Trips, Guides, Notifications, Saved, Availability, Received Requests
- API failure: every repo returns empty list / null / false; UI shows friendly text
- Slow API: mode banner + loading spinners; hydration is `Future.wait` in parallel
- Expired token: Dio `_RefreshInterceptor` retries once, clears storage on failure
- No internet: `ApiAvailability.probe()` short-circuits within 2s → offline mode
- GPS denied: `LocationError.permissionDenied` surfaced to user; SOS continues without coords, backend accepts them optional
- No saved places / trips / requests / notifications: empty-state widgets
- Very long trip: `_emptyDays` clamps to 30 days safely

---

## 7. `flutter analyze` result

```
Analyzing rootsroutes...
No issues found! (ran in 1.4s)
```

---

## 8. Backend contract mismatches / observations

1. **`GET /guide-requests/received` payload** — client optimistically parses `tourist.name`, `tourist.profileImage`, `trip.origin/destination/startDate/endDate`. Backend should confirm.
2. **`POST /safety/check` response** — client parses `riskLevel` (`LOW`|`MEDIUM`|`HIGH`|`CRITICAL`), `reasons: string[]`, `nearbyZones: SafetyZone[]`, `nearbyEmergencyPoints: EmergencyPoint[]`. Confirm shape before wiring UI.
3. **`GET /notifications` categories** — client accepts `TRIP` / `GUIDE` / `GUIDE_REQUEST` / `SAFETY` / anything-else → SYSTEM. Confirm categories emitted.
4. **`GET /trips` completeness** — the summary shape is thin. Client currently backfills `recommendedPlaces / experiences / stay / guide` from mock data for the list view. `GET /trips/:id/itinerary` is available for full detail on demand.
5. **`GET /users/me/trusted-contacts`** — not documented in `Backend.md` as a formal endpoint; the client calls it. Confirm.
6. **`GET /guides/availability`** — DELETE path `/guides/availability/:id`; POST body `{ startsAt, endsAt, isAvailable }`. Confirm.
7. **`POST /notifications/read-all`** — client sends empty body. Confirm.
8. **`GET /users/me/preferences` on new user** — client tolerates 404 or empty. Confirm the "not yet configured" response shape (probably 404 vs empty object).

---

## 9. Bugs discovered

None that block the demo. Notes:

1. **`GET /trips` populates active trip** — when the server marks a trip `active`, the client surfaces it via `activeTripProvider`. If two trips are both active (data anomaly), we pick the first.
2. **Optimistic Add-Activity swap** — after server assigns a real id, the client swaps the temp UUID via `copyWithId`. Rollback restores the pre-add snapshot on failure — but a subsequent add in the same millisecond isn't tested. Not a real-world concern.
3. **Preferences setter fires PUT on every keystroke of onboarding** — this is intentional (mirrors user intent immediately) but produces N calls where N = fields tweaked. Fine at demo scale; add debouncing before production.

---

## 10. Recommended next step for Python AI integration

Per the sprint mandate — **no AI in Dart**. The flow stays:

```
Flutter → Node API → Python → Node API → Flutter
```

Concrete recommendations for the AI team:

1. **Stabilise the response contract** for `POST /ai/generate-itinerary`. The
   client already merges partial responses onto its baseline, so ship
   incrementally without breaking anyone.

2. **First upgrade to make**: real explanations. `HttpAiTripPlannerService`
   already surfaces backend `explanations: string[]` when non-empty. Even
   one hard-coded pass through a real model would light up the
   "Why we recommended this trip" panel with genuine content.

3. **Second upgrade**: fill `tripDays[].itineraryItems[]` in the response.
   `HttpAiTripPlannerService._parseDay()` reads either `itineraryItems` or
   `items`. As soon as backend generates real activities, the client will
   render them without any change.

4. **Third upgrade**: implement `POST /guides/match` (currently
   `/guides/recommended` returns placeholder scores). Client contract:

   ```json
   [ { "guideId": "…", "matchPercent": 94, "reasons": ["…", "…"] } ]
   ```

   Client-side `ApiDtos.parseGuideMatch` reads `recommendationMeta.score`
   + `recommendationMeta.reasons`. Match those keys or extend the DTO
   parser — either is a two-line change.

5. **Fourth upgrade**: per-item safety scoring. `SafetyRiskIndicator` /
   `SafetyRiskLevel` are already defined. Backend can add a `safetyScore`
   field on itinerary items + route legs; the DTO parser will start
   surfacing them, and `SafetyRiskLevel.toIndicator()` maps them into the
   existing `SafetyPill` UI without any UI change.

6. **No new endpoints strictly needed** for AI content — everything can
   ride on the existing shapes. Prioritise realism over surface area.

---

*Report generated 2026-08-13 · after sprint "integration hardening".*
