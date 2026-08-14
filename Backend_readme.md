# ROOTS & ROUTES — Backend Monolith Service

Roots & Routes is a personalized tourism platform. This repository contains the complete, production-ready backend modular monolith built with **Node.js, TypeScript, Fastify, Prisma ORM, and PostgreSQL**.

It is architected specifically to support seamless future integrations of Python AI/ML services and external routing providers (e.g. Google Maps or OSRM) through dedicated abstraction layers.

---

## Architecture Diagram

```text
Flutter App (Client)
        │
        │ HTTPS / REST API
        ▼
Fastify TS Service (Monolith)
        │
        ├─► Prisma ORM ──► PostgreSQL (Primary Database)
        │
        ├─► [Placeholder] AI Integration Layer (Future Python AI microservice)
        │
        └─► [Placeholder] Routing Service Layer (Future Google Maps / OSRM)
```

---

## Technology Stack

* **Runtime**: Node.js (v20+)
* **Language**: TypeScript
* **Web Framework**: Fastify (with Zod type providers, CORS, and JWT)
* **ORM**: Prisma ORM
* **Database**: PostgreSQL (UUID keying)
* **Validation**: Zod (for type-safe request parsing)
* **Hashing**: Bcryptjs (for secure password encryption)
* **Testing**: Vitest (for test execution)

---

## Requirements

Ensure you have the following installed on your system:
* **Node.js** (v24.17.0+ recommended)
* **npm** (v11.13.0+)
* **Docker** & **Docker Compose** (for running the PostgreSQL container)

---

## Installation & Setup

### 1. Install Dependencies
Clone the repository, enter the directory and run:
```bash
npm install
```

### 2. Environment Configuration
Create a `.env` file in the root directory. You can copy the template from `.env.example`:
```bash
cp .env.example .env
```
Inside `.env`, verify or configure the following variables:
* `DATABASE_URL`: Connection string targeting your PostgreSQL instance.
* `JWT_SECRET`: Signature key for encoding JWT access tokens.
* `JWT_REFRESH_SECRET`: Signature key for encoding JWT refresh tokens.
* `PORT`: Port the API server listens on (default is `8000`).
* `NODE_ENV`: Runtime environment (`development`, `production`, or `test`).
* `CORS_ORIGIN`: Allowed origins for cross-resource requests (default `*` for development).

### 3. Database & Docker Setup
We provide a standard development database configuration. Start the PostgreSQL service using:
```bash
docker-compose up -d
```
*Note: If you already have a Postgres container running matching the credentials, you can skip this command.*

### 4. Database Migrations
Synchronize your database schema and run the migrations:
```bash
npx prisma migrate dev
```

### 5. Seeding Demo Data
Seed the database with realistic demo records representing a journey around **Varkala, Kerala** (including destinations, guides, experiences, accommodations, emergency police/medical contact details, and hazard zones):
```bash
npm run prisma:seed
```

---

## Running the Application

### Development Mode (with hot-reload)
```bash
npm run dev
```
The server will boot and listen on http://localhost:8000.

### Production Build & Run
To compile the TypeScript project and run the output build:
```bash
npm run build
npm run start
```

---

## API Documentation (Swagger)

The service automatically compiles Zod validation schemas into OpenAPI schema specifications. 
With the server running, navigate to the following URL in your browser to view the interactive documentation and try out requests:

👉 **http://localhost:8000/docs**

---

## Testing

Run the automated test suite covering authentication verification, ownership constraints on trips, guide profiles, review validations, and geo-distance calculations:
```bash
npm run test
```

---

## Flutter Integration Contract

The Flutter mobile client communicates with this backend independently via HTTP REST APIs.

### Request Headers
Include the following header on all endpoints requiring user authentication:
```http
Authorization: Bearer <your_access_token>
Content-Type: application/json
```

### API Error Format
All errors return a consistent HTTP status code with the following JSON body structure:
```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Request validation failed: /rating Number must be less than or equal to 5"
  }
}
```

### Success Format
Normal resource responses:
```json
{
  "success": true,
  "data": {
    "id": "1a2b3c4d-...",
    "email": "tourist@gmail.com"
  }
}
```

List query responses with pagination details:
```json
{
  "success": true,
  "data": [...],
  "pagination": {
    "page": 1,
    "limit": 20,
    "total": 100,
    "totalPages": 5
  }
}
```

---

## Future Python AI & Routing Integration

The project includes abstraction files that act as clear contracts for future backend extensions:
* `src/services/ai/ai.service.ts`: Exposes mock AI interfaces (`AiTripPlanner`, `AiGuideMatcher`, `AiSafetyScorer`, etc.) which currently rank/generate items deterministically. In the future, these methods will trigger internal HTTP requests to the Python AI service.
* `src/services/routing/routing.service.ts`: Exposes `RoutingService` to compute distances and travel times. This will be updated to point to OSRM or Google Maps API.
