# ROOTS & ROUTES

**AI-powered, safety-aware tourism — from your first idea to home.**

> ROUTES → AI helps travelers find the best route, itinerary and stops based on time, budget, transport and interests.
>
> ROOTS  → Travelers discover local guides, homestays, food and community-based experiences.
>
> SAFETY → Verified guides, safety-aware routes, emergency assistance and (opt-in) geofenced alerts.
>
> LIVELIHOOD → Local guides and community stays get digital visibility and earnings.

The hackathon MVP focuses on the **Bangalore → Varkala, Kerala** journey and is architected so more destinations, real backends, and Python ML services can be plugged in without touching the UI.

---

## Table of contents

- [What's in the box](#whats-in-the-box)
- [Screens](#screens)
- [Quick start](#quick-start)
- [Architecture](#architecture)
- [Backend integration](#backend-integration)
- [Configuration & secrets](#configuration--secrets)
- [Wiring the real Python AI backend](#wiring-the-real-python-ai-backend)
- [Demo scenario](#demo-scenario)
- [Notes on safety language](#notes-on-safety-language)

---

## What's in the box

- **Flutter + Material 3** app with a modern, warm nature-inspired theme
- **Riverpod** state management, **go_router** navigation
- Clean architecture: `core/`, `features/`, `data/`
- Wired to the **Node/Fastify backend** described in [Backend.md](Backend.md),
  with automatic fallback to in-memory mocks when the backend is unreachable
- Service **abstractions** with both **HTTP** and **mock** implementations for:
  - AI trip planning (`AiTripPlannerService` — mock only for now, wired to
    generate the itinerary client-side while the Python AI layer is being built)
  - Guide matching (`GuideMatchingService`, `GuidesRepository`)
  - Routing (`RouteService`)
  - Destinations (`DestinationsRepository`)
  - Safety zones & geofencing (`SafetyService`, `SafetyRepository`)
  - Auth (`AuthService` → `HttpAuthService` / `MockAuthService`)
- **Rich mock data** for Varkala: 5 destinations, 10 guides, 15 experiences,
  10 stays, 5 safety zones, emergency points
- **Explainable AI** UI: every recommendation explains itself
- Not built (intentionally, per hackathon MVP rule): payments, full hotel
  booking, blockchain, complex social features

---

## Screens

Tourist journey (fully wired):

1. Splash / auth gate
2. Sign in / sign up (role: Traveler or Local Guide)
3. Onboarding — travel style, interests, budget, transport, safety
4. Home — hero planner card, explore destinations, active trip, local grid, safety card
5. Trip Planner — 7 steps (where, when, who, interests, budget, transport, safety)
6. AI generating screen (Understanding → Routes → Experiences → Guides → Safety → Optimizing)
7. Trip result — hero, explainable AI, route, places, stay, guide (AI match %), experiences
8. Routes — 5 alternatives, custom map placeholder, per-leg breakdown, AI-ranked
9. Itinerary — day-by-day, mark-visited, remove, local tips, safety pill per activity
10. Guides list + guide profile (bio, languages, expertise, pricing, availability, reviews)
11. Experiences + stays discovery
12. Safety Center — status, zones, emergency contacts
13. Emergency screen — big red SOS, context, quick call
14. Trip tracking — active journey, next stop, quick actions
15. Reviews — after trip, 5 dimensions
16. Profile — preferences, safety prefs, account

---

## Quick start

```bash
# 1. Get dependencies
flutter pub get

# 2. Run the demo. If the Node backend (Backend.md) is running at
#    localhost:8000 it will connect automatically. Otherwise it falls back
#    to in-memory mocks — the whole demo still works either way.
flutter run

# 3. Sign in:
#    * Backend live: use whatever credentials your seed script created
#      (email + password >= 6 chars).
#    * Offline / mock mode: any email + a 4+ char password works.
#      e.g. traveler@rootsroutes.app / demo1234
```

The app compiles for **iOS**, **Android**, **web** and **desktop**.

**Mode indicator.** Look at the pill in the top-right of the Home screen —
green ("Live backend"), amber ("Offline demo · using local mocks"), or blue
("Demo mode · mocks forced"). Tap it to re-probe `/health` after starting
the backend mid-session.

---

## Architecture

```
lib/
├── core/
│   ├── constants/         # AppConfig (env), AppStrings
│   ├── theme/             # Material 3 theme, colors, typography
│   ├── routing/           # go_router with all routes
│   ├── services/          # Abstract services + mock/HTTP impls + Riverpod providers
│   ├── utils/             # Formatters (₹, dates)
│   └── widgets/           # Reusable widgets (RRCard, TagChip, SafetyPill, …)
│
├── features/
│   ├── auth/              # Sign in, sign up, role choice, auth gate
│   ├── onboarding/        # Preference capture
│   ├── home/              # Main shell + Home/Trips tabs
│   ├── trip_planner/      # 7-step wizard + generating + result screens
│   ├── routes/            # Route options + custom-painted "map"
│   ├── itinerary/         # Day-by-day view
│   ├── guides/            # List + profile + guide dashboard
│   ├── experiences/       # Discovery
│   ├── stays/             # Discovery
│   ├── safety/            # Safety center + emergency
│   ├── trip_tracking/     # Active journey view
│   ├── reviews/           # Post-trip 5-star feedback
│   ├── profile/           # User preferences summary
│   └── admin/             # Placeholder for admin dashboards
│
├── data/
│   ├── api/               # Dio client, envelope, DTOs, token storage, /health probe
│   ├── models/            # UserProfile, Trip, Itinerary, Guide, …
│   ├── repositories/      # HTTP/mock hybrid repos (destinations, guides, safety, trips)
│   └── mock/              # Varkala demo data
│
└── main.dart
```

**Contract for adding a new destination:** add its data to `data/mock/*` and
(if the backend is live) to the Node backend's seed. UI is destination-agnostic.

---

## Backend integration

The app talks to the **Node/Fastify monolith** described in
[`Backend.md`](Backend.md). Highlights:

- Base URL is configured via `--dart-define=API_BASE_URL=...` (default
  `http://localhost:8000/api/v1`). Android emulator: use
  `http://10.0.2.2:8000/api/v1`.
- On startup the app calls `GET <host>/health` with a 2s timeout. If it
  responds, HTTP services are wired; otherwise everything falls back to
  in-memory mocks. Every HTTP service also individually falls back to its
  mock on `ApiException`, so a partial outage doesn't crash the UI.
- JWT tokens (access + refresh) are persisted in `SharedPreferences`. A Dio
  interceptor attaches `Authorization: Bearer <access>` on every request
  and does one silent refresh on `401`.
- All backend responses are unwrapped from the standard
  `{ success, data, [pagination] }` envelope. Errors are normalised into a
  typed `ApiException(code, message, statusCode)`.

Wired endpoints (see `lib/data/api/`, `lib/data/repositories/`,
`lib/core/services/http_*.dart`):

| Screen                    | Endpoint                                       |
| ------------------------- | ---------------------------------------------- |
| Sign in / sign up / me    | `POST /auth/login`, `POST /auth/register`, `GET /auth/me`, `POST /auth/logout`, `POST /auth/refresh` |
| Home "Explore" strip      | `GET /destinations`                            |
| Guides tab                | `GET /guides`                                  |
| Guide profile             | `GET /guides/:id`                              |
| "Request guide" button    | `POST /guide-requests`                         |
| Trip generation           | `POST /trips` (itinerary body still generated client-side) |
| Mark activity visited     | `PATCH /itinerary/items/:id`                   |
| Safety center             | `GET /safety/zones`, `GET /safety/emergency-points` |

Not yet wired (easy to add — repositories exist, only UI hookups pending):
notifications, saved places, reviews POST, guide-side received requests,
`GET /destinations/:id/experiences` for destination detail pages.

## Configuration & secrets

All runtime configuration comes from `--dart-define`
(see `lib/core/constants/app_config.dart`). Nothing is hardcoded.

Copy [.env.example](.env.example) to `.env` locally and pass values at
build time:

```bash
flutter run \
  --dart-define=API_BASE_URL=http://localhost:8000/api/v1 \
  --dart-define=FORCE_MOCKS=false
```

**Never** put service-role keys or private keys inside Flutter. Only JWT
tokens obtained via the login endpoint belong on device.

---

## Wiring the real Python AI backend

Flutter never runs ML. It calls an abstract service.

To connect a real Python service, implement `AiTripPlannerService` (see `lib/core/services/ai_trip_planner_service.dart`):

```dart
class HttpAiTripPlannerService implements AiTripPlannerService {
  final Dio _dio;
  HttpAiTripPlannerService(this._dio);

  @override
  Future<GeneratedItinerary> generate(TripRequest request) async {
    final r = await _dio.post(
      '${AppConfig.aiBaseUrl}/ai/generate-itinerary',
      data: request.toApiPayload(),
    );
    return _parseItinerary(r.data);
  }
}
```

Then swap the provider in `lib/core/services/providers.dart`:

```dart
final aiTripPlannerProvider = Provider<AiTripPlannerService>(
  (ref) => HttpAiTripPlannerService(Dio()),
);
```

Same recipe for `GuideMatchingService`, `RouteService`, `SafetyService`. **The UI does not change.**

The expected HTTP contract mirrors `TripRequest.toApiPayload()`:

```json
{
  "origin": "Bangalore",
  "destination": "Varkala",
  "start_date": "...",
  "end_date": "...",
  "budget": 8000,
  "travellers": 1,
  "travel_style": "solo",
  "interests": ["beach","food","culture"],
  "transport": "train",
  "route_preference": "safety-focused",
  "safety_preferences": {
    "avoid_isolated_places": true,
    "avoid_late_night": true,
    "prefer_verified_guides": true,
    "prefer_women_guides": true
  }
}
```

---

## Demo scenario

The following flow works entirely offline against mocks:

- From: **Bangalore**  →  To: **Varkala**
- **3 days**, budget ₹8,000, 1 traveller, solo
- Interests: Beach, Food, Culture
- Transport: Train
- Safety: avoid isolated + avoid late-night + prefer verified guides + prefer women guides

Expected result:

- **VARKALA · 3-day journey**
- Estimated ₹7,650  ·  Route score 91  ·  Safety High  ·  Roots 87
- Recommended route: Malabar Express + verified auto
- 3-day itinerary with Kappil canoe, Kathakali, temple walk, Ayurveda
- **Best-matching guide: Anjali** (verified, woman guide, high AI match)
- Community homestay recommended

---

## Notes on safety language

Deliberate choice: this app **never** claims "100% safe" anything. The vocabulary is:

- "Safety-aware route"
- "Risk indicator"
- "Verified guide"
- "Prototype — always call 112 in an actual emergency"

Demo guides are clearly labelled **Demo Guide**. Real guides in production must pass KYC + community vetting before verification.

---

## License

Hackathon prototype — for demo purposes.
