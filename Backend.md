# ROOTS & ROUTES — Flutter Client Integration Contract

This document provides a highly detailed API integration contract for the Flutter client. 

---

## 1. Global Setup & Standards

### Connection Endpoints
* **Base URL**: `http://localhost:8000/api/v1`
* **Health Check**: `http://localhost:8000/health` (Can be used to test connectivity on startup)
* **Interactive UI Playground**: `http://localhost:8000/docs`

### Headers & Auth Rules
For endpoints requiring authentication, you **must** supply:
```http
Authorization: Bearer <JWT_ACCESS_TOKEN>
Content-Type: application/json
```
For public endpoints, you only need:
```http
Content-Type: application/json
```

---

## 2. Standard Responses

All responses are wrapped in a standard JSON envelope.

### Success Envelope
```json
{
  "success": true,
  "data": { ... } // Single object, list, or status payload
}
```

### Paginated List Success Envelope
List endpoints include a `pagination` metadata field:
```json
{
  "success": true,
  "data": [ ... ],
  "pagination": {
    "page": 1,
    "limit": 20,
    "total": 45,
    "totalPages": 3
  }
}
```

### Error Envelope
Any failure (e.g. invalid inputs, expired tokens, resource missing) returns an appropriate HTTP status code (400, 401, 403, 404, 409, 500) and this body format:
```json
{
  "success": false,
  "error": {
    "code": "RESOURCE_NOT_FOUND", // Specific machine-readable code
    "message": "The requested guide profile does not exist." // Human-readable description
  }
}
```

---

## 3. Detailed Endpoint Registry

### 3.1 Auth Module (Prefix: `/api/v1/auth`)

#### A. User Registration (`POST /auth/register`)
Creates a new user account.
* **Headers**: `Content-Type: application/json`
* **Body Parameters**:
  * `email` (string, required, valid email format)
  * `password` (string, required, min 6 characters)
  * `name` (string, required, min 2 characters)
  * `phone` (string, required)
  * `role` (enum: `TOURIST`, `GUIDE`, `ADMIN`, default: `TOURIST`)
  * `profileImage` (string, optional, valid URL format)
* **Response (201 Created)**:
  ```json
  {
    "success": true,
    "data": {
      "user": {
        "id": "e3020abf-7981-4ef8-a28a-c4542de34be8",
        "email": "tourist@gmail.com",
        "name": "Aditya Sen",
        "phone": "+919876543210",
        "role": "TOURIST",
        "profileImage": null,
        "isVerified": false,
        "createdAt": "2026-08-12T14:37:03.000Z"
      }
    }
  }
  ```

#### B. User Login (`POST /auth/login`)
Authenticates user and returns access/refresh tokens.
* **Headers**: `Content-Type: application/json`
* **Body Parameters**:
  * `email` (string, required)
  * `password` (string, required)
* **Response (200 OK)**:
  ```json
  {
    "success": true,
    "data": {
      "accessToken": "eyJhbGciOi...",
      "refreshToken": "eyJhbGciOi...",
      "user": {
        "id": "e3020abf-7981-4ef8-a28a-c4542de34be8",
        "email": "tourist@gmail.com",
        "name": "Aditya Sen",
        "role": "TOURIST",
        "isVerified": false
      }
    }
  }
  ```

#### C. Get Current Authenticated User Info (`GET /auth/me`)
Retrieves the logged-in user profile info.
* **Headers**: `Authorization: Bearer <Token>`
* **Response (200 OK)**:
  ```json
  {
    "success": true,
    "data": {
      "user": {
        "id": "e3020abf-7981-4ef8-a28a-c4542de34be8",
        "email": "tourist@gmail.com",
        "name": "Aditya Sen",
        "phone": "+919876543210",
        "role": "TOURIST",
        "profileImage": null,
        "isVerified": false,
        "createdAt": "2026-08-12T14:37:03.000Z"
      }
    }
  }
  ```

#### D. Refresh Token (`POST /auth/refresh`)
Issues a new short-lived access token using a long-lived refresh token.
* **Headers**: `Content-Type: application/json`
* **Body Parameters**:
  * `refreshToken` (string, required)
* **Response (200 OK)**:
  ```json
  {
    "success": true,
    "data": {
      "accessToken": "new_eyJhbGci..."
    }
  }
  ```

#### E. Logout (`POST /auth/logout`)
Informs backend to logout. Flutter client should wipe the tokens locally.
* **Response (200 OK)**:
  ```json
  {
    "success": true,
    "data": {
      "message": "Logged out successfully"
    }
  }
  ```

---

### 3.2 Users Module (Prefix: `/api/v1/users`)

#### A. Fetch Profile (`GET /users/me`)
Equivalent to `/auth/me`.
* **Headers**: `Authorization: Bearer <Token>`
* **Response (200 OK)**: Standard user response envelope.

#### B. Update Profile (`PATCH /users/me`)
Updates user metadata info.
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**:
  * `name` (string, optional, min 2 chars)
  * `phone` (string, optional)
  * `profileImage` (string, optional, valid URL format)
* **Response (200 OK)**:
  ```json
  {
    "success": true,
    "data": {
      "user": {
        "id": "e3020abf-7981-4ef8-a28a-c4542de34be8",
        "email": "tourist@gmail.com",
        "name": "Aditya Sen Updated",
        "phone": "+919999900000",
        "role": "TOURIST",
        "profileImage": "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d",
        "isVerified": false
      }
    }
  }
  ```

#### C. Delete User (`DELETE /users/me`)
Wipes user account and profile cascade.
* **Headers**: `Authorization: Bearer <Token>`
* **Response (200 OK)**: `{ "success": true, "data": { "message": "User profile deleted successfully" } }`

#### D. Fetch Tourist Preferences (`GET /users/me/preferences`)
Gets tourist profile interests, styles, and safety rules.
* **Headers**: `Authorization: Bearer <Token>`
* **Response (200 OK)**:
  ```json
  {
    "success": true,
    "data": {
      "userId": "e3020abf-7981-4ef8-a28a-c4542de34be8",
      "travelStyle": "ADVENTURE",
      "budgetPreference": "MEDIUM",
      "preferredTransport": "TRAIN",
      "interests": ["Beaches", "Surfing"],
      "safetyPreferences": {
        "avoidIsolatedAreas": true,
        "avoidLateNightTravel": false,
        "preferVerifiedGuides": true,
        "preferWomenGuides": false
      },
      "preferredGuideGender": "ANY",
      "preferredLanguages": ["English", "Hindi"]
    }
  }
  ```

#### E. Update Tourist Preferences (`PUT /users/me/preferences`)
Creates or replaces preferences schema.
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**:
  * `travelStyle` (string, optional)
  * `budgetPreference` (string, optional)
  * `preferredTransport` (string, optional)
  * `interests` (array of strings, optional)
  * `safetyPreferences` (object, optional, e.g. keys: `avoidIsolatedAreas`, `avoidLateNightTravel`, `preferVerifiedGuides`, `preferWomenGuides`)
  * `preferredGuideGender` (string, optional)
  * `preferredLanguages` (array of strings, optional)
* **Response (200 OK)**: Returns the updated preference object structure.

---

### 3.3 Destinations Module (Prefix: `/api/v1/destinations`)

#### A. Get Destinations List (`GET /destinations`)
* **Query Parameters (Filters)**:
  * `city` (string, optional, e.g. `Varkala`)
  * `category` (enum: `BEACH`, `NATURE`, `TEMPLE`, `HISTORIC`, `ADVENTURE`, `CULTURE`, `WELLNESS`, `FOOD`, optional)
  * `page` (number or string, optional, default: 1)
  * `limit` (number or string, optional, default: 20)
* **Response (200 OK)**:
  ```json
  {
    "success": true,
    "data": [
      {
        "id": "a9010abf-4720-4df8-b58c-c4182de4c001",
        "name": "Varkala Beach (Papanasam)",
        "slug": "varkala-beach-papanasam",
        "description": "A gorgeous beach known for its dramatic red cliffs and holy natural springs.",
        "city": "Varkala",
        "state": "Kerala",
        "country": "India",
        "latitude": 8.7368,
        "longitude": 76.7029,
        "category": "BEACH",
        "bestTimeToVisit": "November to March",
        "entryFee": 0,
        "averageVisitDuration": 120,
        "imageUrl": "https://images.unsplash.com/photo-1589308078059-be1415eab4c3"
      }
    ],
    "pagination": { "page": 1, "limit": 10, "total": 15, "totalPages": 2 }
  }
  ```

#### B. Get Destination Details (`GET /destinations/:id`)
* **URL Params**: `:id` (Can be UUID or Slug value, e.g., `/destinations/varkala-beach-papanasam`)
* **Response (200 OK)**: Complete destination object.

#### C. Get Destination Experiences (`GET /destinations/:id/experiences`)
* **URL Params**: `:id` (UUID or Slug value)
* **Response (200 OK)**:
  ```json
  {
    "success": true,
    "data": [
      {
        "id": "e302abfd-1234-4e44-b58c-b6a12df0cb01",
        "destinationId": "a9010abf-4720-4df8-b58c-c4182de4c001",
        "name": "Surf Lessons at Varkala Beach",
        "description": "Learn to catch waves from certified local surf instructors.",
        "category": "Adventure Sports",
        "durationMinutes": 120,
        "price": 1500,
        "location": "Papanasam Beach Front",
        "providerName": "Soul & Surf School",
        "imageUrl": "https://images.unsplash.com/photo-1502680390469-be75c86b636f",
        "rating": 4.8,
        "isActive": true
      }
    ]
  }
  ```

#### D. Get Destination Accommodations (`GET /destinations/:id/accommodations`)
* **URL Params**: `:id` (UUID or Slug value)
* **Response (200 OK)**:
  ```json
  {
    "success": true,
    "data": [
      {
        "id": "h712abfd-4321-4e44-b58c-b6a12df0ab88",
        "destinationId": "a9010abf-4720-4df8-b58c-c4182de4c001",
        "name": "The Cliff Top Luxury Resort",
        "description": "Luxury resort offering breathtaking infinity pool views.",
        "address": "North Cliff Walkway, Varkala",
        "latitude": 8.7398,
        "longitude": 76.7018,
        "pricePerNight": 6500,
        "rating": 4.5,
        "amenities": ["Wifi", "Pool", "AC", "Ocean View"],
        "imageUrl": "https://images.unsplash.com/photo-1566073771259-6a8506099945",
        "isVerified": true
      }
    ]
  }
  ```

---

### 3.4 Guides Module (Prefix: `/api/v1/guides`)

#### A. Fetch Guides List (`GET /guides`)
* **Query Parameters**: `location`, `language`, `gender` (`MALE`|`FEMALE`|`ANY`), `verified` (`true`|`false`), `page`, `limit`
* **Response (200 OK)**: Paginated array of guide profiles with nested `user` details (name, profileImage, verified indicator).

#### B. Fetch Guide Profile (`GET /guides/:id`)
* **URL Params**: `:id` (Guide UUID)
* **Response (200 OK)**: Full guide profile object.

#### C. Create Guide Profile (`POST /guides/profile`)
Enables a user registered with the `GUIDE` role to instantiate their profile.
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**:
  * `bio` (string, required, min 10 characters)
  * `location` (string, required)
  * `languages` (array of strings, required)
  * `specializations` (array of strings, required)
  * `experienceYears` (number, required, integer >= 0)
  * `pricePerDay` (number, required, positive float)
* **Response (201 Created)**: Created guide profile.

#### D. Update Guide Profile (`PATCH /guides/profile`)
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**: `bio`, `location`, `languages`, `specializations`, `experienceYears`, `pricePerDay`, `isAvailable` (boolean)
* **Response (200 OK)**: Updated guide profile details.

#### E. Fetch Guide Self Details (`GET /guides/me`)
* **Headers**: `Authorization: Bearer <Token>` (User must be a Guide)
* **Response (200 OK)**: Returns the current guide profile.

#### F. Fetch Recommended Guides (`GET /guides/recommended`)
* **Response (200 OK)**:
  Returns active guides ordered by verification, high rating, and experience. It includes `recommendationMeta` with a score and matching reasons for UI badges.
  ```json
  {
    "success": true,
    "data": {
      "isAiMatched": false,
      "note": "This is a deterministic placeholder. Will call python AI matching engine later.",
      "guides": [
        {
          "id": "g823abfd-...",
          "bio": "Expert in Varkala cliff surfing...",
          "rating": 4.9,
          "recommendationMeta": {
            "score": 95,
            "reasons": ["High Rating", "Available now"]
          }
        }
      ]
    }
  }
  ```

---

### 3.5 Guide Requests Module (Prefix: `/api/v1/guide-requests`)

#### A. Submit Guide Request (`POST /guide-requests`)
Sent by Tourist to a Guide.
* **Headers**: `Authorization: Bearer <Token>` (Tourist only)
* **Body Parameters**:
  * `guideId` (UUID, required)
  * `tripId` (UUID, optional)
  * `message` (string, optional)
  * `requestedDate` (string, required, ISO date format)
* **Response (210 Created)**: Created request object (status starts as `PENDING`).

#### B. Fetch Sent Guide Requests (`GET /guide-requests`)
* **Headers**: `Authorization: Bearer <Token>` (Tourist only)
* **Response (200 OK)**: Lists all requests sent by this tourist.

#### C. Fetch Received Guide Requests (`GET /guide-requests/received`)
* **Headers**: `Authorization: Bearer <Token>` (Guide only)
* **Response (200 OK)**: Lists all requests received by this guide.

#### D. Accept / Reject / Cancel Requests
All routes require `Authorization: Bearer <Token>`.
* **Cancel Request (`POST /guide-requests/:id/cancel`)**: Tourist cancels. (Allowed only if status is `PENDING`).
* **Accept Request (`POST /guide-requests/:id/accept`)**: Assigned Guide accepts.
* **Reject Request (`POST /guide-requests/:id/reject`)**: Assigned Guide rejects.
* **Response (200 OK)**: Returns the updated guide request object (status: `CANCELLED`, `ACCEPTED`, or `REJECTED`).

---

### 3.6 Trips & Itineraries (Prefix: `/api/v1`)

#### A. Create Trip Plan (`POST /trips`)
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**:
  * `origin`, `destination` (strings, required)
  * `startDate`, `endDate` (ISO dates, required)
  * `travellerCount` (int >= 1)
  * `budget` (positive number)
  * `travelStyle` (string)
  * `transportPreference` (string)
* **Response (201 Created)**:
  Returns created trip object. *Note: Backend automatically populates the `TripDay` records in the database covering every day between start and end date.*

#### B. Fetch Trips (`GET /trips`)
* **Response (200 OK)**: Lists all trips owned by the user with nested `tripDays`.

#### C. Fetch Trip Itinerary (`GET /trips/:tripId/itinerary`)
* **URL Params**: `:tripId`
* **Response (200 OK)**: Lists all trip days and their nested `itineraryItems` sorted by `orderIndex`.

#### D. Add Trip Day (`POST /trips/:tripId/days`)
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**: `dayNumber` (int), `date` (ISO date), `title` (string), `description` (string, optional)
* **Response (201 Created)**: Created `TripDay`.

#### E. Add Activity to Itinerary (`POST /trips/:tripId/items`)
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**:
  * `tripDayId` (UUID, required)
  * `destinationId` (UUID, optional)
  * `experienceId` (UUID, optional)
  * `title` (string, required)
  * `description` (string, optional)
  * `startTime`, `endTime` (strings, optional, e.g., `09:00`)
  * `durationMinutes` (number, required)
  * `estimatedCost` (number, optional, default: 0)
  * `latitude`, `longitude` (numbers, optional)
  * `orderIndex` (number, required, integer >= 0)
* **Response (201 Created)**: Created `ItineraryItem`.

#### F. Update Activity Status / Time / Order (`PATCH /itinerary/items/:id`)
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**: `status` (enum: `PLANNED`, `VISITED`, `SKIPPED`), `startTime`, `endTime`, `orderIndex`, `title`, `description`
* **Response (200 OK)**: Updated `ItineraryItem`.

#### G. Delete Activity (`DELETE /itinerary/items/:id`)
* **Response (200 OK)**: `{ "success": true, "data": { "message": "Itinerary item deleted successfully" } }`

---

### 3.7 Saved & Reviews Module (Prefix: `/api/v1`)

#### A. Save Place / Favorite (`POST /saved`)
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**: Must specify **exactly one** of `destinationId`, `experienceId`, or `accommodationId`.
* **Response (201 Created / 200 OK)**:
  ```json
  {
    "success": true,
    "data": {
      "id": "s823abfd-...",
      "userId": "uuid-here",
      "destinationId": "uuid-here",
      "createdAt": "2026-08-12T14:37:03.000Z"
    }
  }
  ```

#### B. Fetch Saved Favorites (`GET /saved`)
* **Response (200 OK)**: Returns list of saved favorites with populated `destination`, `experience`, or `accommodation` object.

#### C. Remove Favorite (`DELETE /saved/:id`)
* **URL Params**: `:id` (Saved record ID)
* **Response (200 OK)**: `{ "success": true, "data": { "message": "Saved place removed successfully" } }`

#### D. Post Review (`POST /reviews`)
* **Headers**: `Authorization: Bearer <Token>`
* **Body Parameters**:
  * Must specify **exactly one** of `guideId`, `destinationId`, `experienceId`, or `accommodationId`.
  * `rating` (integer between `1` and `5`)
  * `comment` (string, min 5 characters)
* **Response (201 Created)**:
  Created review object. *Note: Backend automatically recalculates average rating and review counts on the target Guide, Experience, or Accommodation details.*

#### E. Fetch Entity Reviews (`GET /guides/:id/reviews`, `/destinations/:id/reviews`, etc.)
* **Response (200 OK)**: Array of reviews including reviewer's `name` and `profileImage` for displaying testimonials.

---

### 3.8 Safety & Alerts (Prefix: `/api/v1/safety`)

#### A. Get Safety Hotspots (`GET /safety/zones`)
* **Response (200 OK)**:
  Returns active warning boundaries:
  ```json
  {
    "success": true,
    "data": [
      {
        "id": "sf010abf-...",
        "name": "Varkala Cliff Edge Erosion",
        "description": "Geological instability. Keep a safe distance from unbarricaded edges.",
        "latitude": 8.7396,
        "longitude": 76.7019,
        "radius": 100,
        "riskLevel": "MEDIUM",
        "active": true
      }
    ]
  }
  ```

#### B. Get Emergency Services (`GET /safety/emergency-points`)
* **Response (200 OK)**: Array of emergency points (police stations, hospitals, fire services, and help desks).

#### C. Find Nearby Services (`GET /safety/nearby`)
* **Query Parameters**:
  * `latitude` (string, required)
  * `longitude` (string, required)
  * `radiusKm` (string, optional, default: 10)
* **Response (200 OK)**:
  Returns safety alerts and emergency help desks sorted by distance relative to search point:
  ```json
  {
    "success": true,
    "data": {
      "emergencyPoints": [
        {
          "id": "e911-...",
          "name": "Govt. Taluk Hospital Varkala",
          "type": "HOSPITAL",
          "phone": "0470-2602339",
          "address": "Hospital Rd, Maidanam, Varkala",
          "latitude": 8.7335,
          "longitude": 76.7199,
          "distanceKm": 2.213
        }
      ],
      "safetyZones": [...]
    }
  }
  ```

---

### 3.9 Notifications (Prefix: `/api/v1/notifications`)

#### A. Fetch Notifications (`GET /notifications`)
* **Headers**: `Authorization: Bearer <Token>`
* **Response (200 OK)**: Array of user notifications (types: `GUIDE_REQUEST`, `TRIP`, `SAFETY`, `SYSTEM`).

#### B. Mark as Read (`PATCH /notifications/:id/read`)
* **URL Params**: `:id` (Notification UUID)
* **Response (200 OK)**: Updated notification with `isRead: true`.
