# Backend & Python AI — integration status

Status of the items originally requested from the Node/Fastify + Python teams,
now that the backend has shipped the changes in [Backend.md](Backend.md).

**Legend**
- ✅ **Done** — backend shipped + Flutter wired end-to-end
- 🟡 **Partial** — backend shipped, Flutter wiring in progress or minimal
- 🟢 **Ready on backend, not yet on client** — client work owned by the Flutter team
- 🔴 **Not shipped yet**

---

## 1. Auth / users

| # | Item | Backend | Client | Notes |
|---|------|---------|--------|-------|
| 1.1 | E.164 phone validation on register (`INVALID_PHONE`) | ✅ | ✅ | Sign-up form now collects phone with client-side E.164 regex; `HttpAuthService` sends it; `sign_up_screen.dart` maps `INVALID_PHONE` → human message. |
| 1.2 | Gender on user + guide DTOs | ✅ | ✅ | `ApiDtos.parseGuide` reads `user.gender == 'FEMALE'` → `LocalGuide.isWoman`. Match-scoring already respects `preferWomenGuides`. |
| 1.3 | `GET/PUT /users/me/preferences` | ✅ (contract) | 🟢 | Client-side `TouristPreferences` model + parser exist (`ApiDtos.parsePreferences`, `preferencesToBackend`). Still need to: **(a)** call `GET` after login to hydrate, **(b)** call `PUT` when onboarding/profile changes. |
| 1.4 | Avatar upload | 🔴 | 🔴 | Deferred — nice-to-have. |

---

## 2. Trips & itineraries

| # | Item | Backend | Client | Notes |
|---|------|---------|--------|-------|
| 2.1 | `POST /trips` returns populated `tripDays` | ✅ | ✅ | `TripsApiRepository.createTrip` now returns `(id, days)`. |
| 2.2 | Bulk itinerary items (`POST /trips/:id/items/bulk`) | ✅ | ✅ | Called from `TripGeneratingScreen` after `createTrip`. Client generates activities locally (waiting for AI planner to fill them server-side), then POSTs them in one transaction. |
| 2.3 | Route options (`POST /trips/:id/routes/rank`) | ✅ | 🟡 | `HttpRouteService.rankForTrip` implemented + wired via `httpRouteServiceProvider`. Not yet called from the Routes screen — planner still fetches pre-trip options from the mock. Follow-up: when a trip is persisted, re-fetch and swap the list. |
| 2.4 | `GET /trips` at sign-in | ✅ (contract) | 🟢 | Not called yet. Add to `AuthGate` after `restore()`. |

---

## 3. AI / Python service

| # | Item | Backend | Client | Notes |
|---|------|---------|--------|-------|
| 3.1 | `POST /ai/generate-itinerary` proxy | ✅ (mock impl on server) | ✅ | `HttpAiTripPlannerService` calls it and merges the response on top of the local baseline — resilient to partial payloads. Provider swaps to HTTP when API is live. Falls back to `MockAiTripPlannerService` on any error. |
| 3.2 | Guide matching scores | 🟡 (deterministic placeholder) | ✅ | `GuidesRepository.recommended` already parses `recommendationMeta.score` + `reasons`. Real Python numbers plug in without a client change. |
| 3.3 | Safety scoring per POI/route/activity | 🔴 | 🟢 | Client renders `SafetyIndicator.high/moderate/caution` from hard-coded values today. When backend enriches DTOs with `safetyScore`, `ApiDtos` + the itinerary parser will surface it. |

---

## 4. Reviews

| # | Item | Backend | Client | Notes |
|---|------|---------|--------|-------|
| 4.1 | Multi-dimensional `ratings` body + `tripId` | ✅ | ✅ | `ReviewScreen` posts `{ tripId, guideId, ratings: {route, guide, places, safety, costAccuracy}, comment }`. Server averages for compatibility. |

---

## 5. Guide-side flows

| # | Item | Backend | Client | Notes |
|---|------|---------|--------|-------|
| 5.1 | `GET /guides/me/stats` | ✅ | ✅ | Guide dashboard now shows real earnings-this-month, requests count, and average rating (falls back to `0/0/—` when offline). |
| 5.2 | `GET /guide-requests/received` | ✅ (contract) | 🟢 | Not wired yet — needs a list widget on the guide dashboard. |
| 5.3 | Guide availability CRUD | ✅ (contract) | 🔴 | Not yet exposed in UI; deferred until MVP+1. |

---

## 6. Notifications

| # | Item | Backend | Client | Notes |
|---|------|---------|--------|-------|
| 6.1 | Server-side notification feed | 🔴 (`GET /notifications` not in shipped list) | 🟡 | Client feed is local (`NotificationsController`). When the endpoint lands we'll merge server events. |
| 6.2 | Push token registration (`POST /users/me/push-tokens`) | ✅ | 🟡 | `SafetyApiRepository.registerPushToken(token, platform)` is implemented. Actual FCM/APNs setup (`firebase_messaging`, iOS entitlements) is a separate piece of work — call site is ready. |

---

## 7. Safety

| # | Item | Backend | Client | Notes |
|---|------|---------|--------|-------|
| 7.1 | Trusted contacts CRUD (`POST /users/me/trusted-contacts`) + trip share (`POST /trips/:id/share`) | ✅ | ✅ | Dedicated **Trusted Contacts** screen (`trusted_contacts_screen.dart`) reachable from **Settings → Safety**. Safety Center's "Share trip" now hits the real endpoint when the user has contacts on file; falls back to clipboard copy otherwise. |
| 7.2 | Real SOS pipeline (`POST /safety/sos`) | ✅ | ✅ | Emergency screen fires `postSos(lat, lng, tripId)` before opening the dialer. Alert id is surfaced in the local notification feed. Coordinates are demo values until we add background location — see 7.3. |
| 7.3 | Geofence-triggered push notifications | 🔴 | 🔴 | Requires background location + push. Deferred. |

---

## 8. Saved / favourites

| # | Item | Backend | Client | Notes |
|---|------|---------|--------|-------|
| 8.1 | `POST /saved`, `GET /saved`, `DELETE /saved/:id` | ✅ (contract) | 🔴 | No bookmark UI on client yet. On backlog. |

---

## 9. Seed data

Backend re-seeded with genders on guides and multi-dim ratings on reviews.
Client renders whatever's returned; no code change needed. As the seed
expands (more destinations, POIs, experiences), the app auto-picks it up.

---

## 10. Health & version handshake

| # | Item | Backend | Client | Notes |
|---|------|---------|--------|-------|
| 10.1 | `/health` returns `{ success, data: { version, uptime } }` | ✅ | ✅ | `ApiAvailability` parses the envelope and exposes `version`/`uptimeSeconds`. The **live** pill in the top-right now reads `Live · v0.4.2`. Also visible in **Settings → Backend**. |

---

## What's left on the Flutter side

The remaining 🟢 items — all owned by us, not the backend:

1. **§1.3** — hydrate `TouristPreferences` at sign-in and PUT on change
2. **§2.3** — call `rankForTrip` from the Routes screen once a trip is persisted
3. **§2.4** — call `GET /trips` after `restore()` in `AuthGate`
4. **§5.2** — render `GET /guide-requests/received` on the guide dashboard
5. **§6.1** — merge `GET /notifications` into the local feed once shipped
6. **§6.2** — add `firebase_messaging`, call `registerPushToken` on token refresh
7. **§8** — expose Save buttons on destination / experience / stay cards

None of these block the demo — they're polish for the follow-up sprint.

---

## Backend items still outstanding

- **§3.3** — Python-scored safety per POI/route/activity
- **§5.3** — guide availability write endpoints in UI (spec exists)
- **§6.1** — `GET /notifications` + `PATCH /notifications/:id/read`
- **§7.3** — geofence-triggered push
- **§1.4** — avatar upload

Ping the Flutter team when any of those are ready and we'll wire them in
the same way — the abstractions are already in place.
