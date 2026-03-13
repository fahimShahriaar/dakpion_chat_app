# Dakpion Chat Backend — Developer Guide

> Complete setup, configuration, and development guide for frontend engineers.

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [System Requirements](#2-system-requirements)
3. [Cloning & Installation](#3-cloning--installation)
4. [Environment Configuration](#4-environment-configuration)
5. [Running Services Locally](#5-running-services-locally)
6. [Running the Backend Server](#6-running-the-backend-server)
7. [Database Setup & Seeding](#7-database-setup--seeding)
8. [Authentication Flow](#8-authentication-flow)
9. [Error Handling](#9-error-handling)
10. [Test Users](#10-test-users)
11. [API Versioning Strategy](#11-api-versioning-strategy)
12. [Development Workflow](#12-development-workflow)
13. [Debugging Guide](#13-debugging-guide)
14. [Testing Instructions](#14-testing-instructions)

> **See also:** [API Reference](./API_REFERENCE.md) · [WebSocket Guide](./WEBSOCKET_GUIDE.md) · [Postman Collection](./postman/)

---

## 1. Project Overview

Dakpion is a production-grade, real-time chat backend that powers messaging features similar to WhatsApp, Telegram, and Messenger. It is built for horizontal scalability and supports millions of users with real-time delivery.

### Core Services

| Service | Description |
|---|---|
| **Authentication** | Register, login, JWT token pair (access + refresh), token rotation, password reset, email verification |
| **User Service** | Profile CRUD, user search, block/unblock, device management, settings |
| **Chat Service** | Private & group conversations, send/edit/delete messages, reactions, pinning, muting, read/delivery receipts |
| **Presence Service** | Real-time online/offline/away/typing status via Redis with TTL-based expiry |
| **Notification Service** | Push notifications via Firebase Cloud Messaging (FCM), in-app notification list |
| **Media Service** | File uploads via AWS S3 presigned URLs, thumbnail generation with Sharp, chunked uploads for large files |
| **Search Service** | Full-text search across messages, users, and groups via Elasticsearch |
| **Moderation Service** | User reporting, admin review, ban/unban, basic spam detection |
| **Analytics Service** | DAU (HyperLogLog), message counters, hourly stats, admin dashboard |

### Communication Model

```
┌──────────────┐       HTTPS (REST)        ┌──────────────────────┐
│   Frontend   │ ◄──────────────────────►  │   Express REST API   │
│   Client     │                            │   /api/v1/*          │
│              │       WSS (Socket.IO)      │                      │
│              │ ◄──────────────────────►  │   WebSocket Server   │
└──────────────┘                            └──────────────────────┘
```

- **REST API** — Used for CRUD operations: auth, user management, conversations, media, search, admin.
- **WebSocket (Socket.IO)** — Used for real-time events: message delivery, typing indicators, presence updates, read receipts.

---

## 2. System Requirements

Install the following tools before starting:

| Tool | Required Version | Install Link |
|---|---|---|
| **Node.js** | ≥ 20.0.0 | https://nodejs.org/en/download |
| **npm** | ≥ 10 (ships with Node 20) | Included with Node.js |
| **Docker** | ≥ 24.0 | https://docs.docker.com/get-docker/ |
| **Docker Compose** | ≥ 2.20 | Included with Docker Desktop |
| **Git** | ≥ 2.40 | https://git-scm.com/downloads |

### Optional (if not using Docker for infrastructure)

| Tool | Version | Install Link |
|---|---|---|
| MongoDB | 7.x | https://www.mongodb.com/docs/manual/installation/ |
| Redis | 7.x | https://redis.io/docs/getting-started/ |
| Kafka | 3.x | https://kafka.apache.org/quickstart |
| Elasticsearch | 8.12.x | https://www.elastic.co/guide/en/elasticsearch/reference/current/install-elasticsearch.html |

### Verify Installation

```bash
node --version    # v20.x.x
npm --version     # 10.x.x
docker --version  # Docker version 24.x.x
git --version     # git version 2.x.x
```

---

## 3. Cloning & Installation

### Step 1 — Clone the Repository

```bash
git clone <repository-url>
cd dakpion_backend
```

### Step 2 — Install Dependencies

```bash
npm install
```

### Step 3 — Configure Environment Variables

```bash
cp .env.example .env
```

Edit `.env` with your local values (see [Section 4](#4-environment-configuration)).

### Step 4 — Start Infrastructure Services

```bash
docker-compose up -d mongo1 mongo2 mongo3 redis kafka zookeeper elasticsearch
```

### Step 5 — Start the Backend Server

```bash
npm run dev
```

You should see:

```
╔══════════════════════════════════════════════════╗
║     Dakpion Chat Backend Server Started          ║
║──────────────────────────────────────────────────║
║  Environment:  development                       ║
║  Port:         3000                              ║
║  API Version:  v1                                ║
╚══════════════════════════════════════════════════╝
```

---

## 4. Environment Configuration

Copy `.env.example` to `.env` and configure the values below. Variables marked with `*` are required.

```env
# ──────────────── Application ────────────────
NODE_ENV=development              # Environment: development | production | test
PORT=3000                         # HTTP server port
API_VERSION=v1                    # API route prefix version

# ──────────────── MongoDB * ────────────────
MONGODB_URI=mongodb://localhost:27017/dakpion_chat
                                  # MongoDB connection string (replica set for production)
MONGODB_URI_TEST=mongodb://localhost:27017/dakpion_chat_test
                                  # Separate DB for tests so dev data is not affected
MONGODB_POOL_SIZE=50              # Max number of connections in pool
MONGODB_MAX_IDLE_TIME=30000       # Close idle connections after 30s

# ──────────────── Redis ────────────────
REDIS_HOST=localhost              # Redis server hostname
REDIS_PORT=6379                   # Redis server port
REDIS_PASSWORD=                   # Redis password (leave empty for local)
REDIS_DB=0                        # Redis database number
REDIS_KEY_PREFIX=dakpion:         # Key prefix to avoid collisions

# ──────────────── Kafka ────────────────
KAFKA_BROKERS=localhost:9092      # Comma-separated Kafka broker addresses
KAFKA_CLIENT_ID=dakpion-backend   # Kafka client identifier
KAFKA_GROUP_ID=dakpion-consumer-group  # Consumer group ID

# ──────────────── JWT * ────────────────
JWT_SECRET=your-super-secret-jwt-key-change-in-production
                                  # Secret for signing access tokens
JWT_EXPIRES_IN=15m                # Access token lifespan (15 minutes)
JWT_REFRESH_SECRET=your-super-secret-refresh-key-change-in-production
                                  # Secret for signing refresh tokens
JWT_REFRESH_EXPIRES_IN=7d         # Refresh token lifespan (7 days)

# ──────────────── AWS S3 ────────────────
AWS_REGION=us-east-1              # AWS region for S3
AWS_ACCESS_KEY_ID=your-access-key # IAM access key
AWS_SECRET_ACCESS_KEY=your-secret-key  # IAM secret key
S3_BUCKET_NAME=dakpion-media      # S3 bucket name for media storage
S3_PRESIGNED_URL_EXPIRY=3600      # Presigned URL validity in seconds (1 hour)

# ──────────────── Elasticsearch ────────────────
ELASTICSEARCH_NODE=http://localhost:9200  # Elasticsearch endpoint
ELASTICSEARCH_USERNAME=           # Basic auth username (optional)
ELASTICSEARCH_PASSWORD=           # Basic auth password (optional)

# ──────────────── Firebase ────────────────
FIREBASE_PROJECT_ID=dakpion-chat  # Firebase project ID for push notifications
FIREBASE_CREDENTIALS_PATH=./config/firebase-credentials.json
                                  # Path to Firebase service account JSON

# ──────────────── Rate Limiting ────────────────
RATE_LIMIT_WINDOW_MS=900000       # Rate limit window (15 minutes in ms)
RATE_LIMIT_MAX_REQUESTS=100       # Max requests per window per user/IP

# ──────────────── CORS ────────────────
CORS_ORIGIN=http://localhost:3001 # Allowed origin for frontend app

# ──────────────── Logging ────────────────
LOG_LEVEL=debug                   # Log level: error | warn | info | http | debug
LOG_FORMAT=combined               # Morgan log format

# ──────────────── App Limits ────────────────
MAX_GROUP_MEMBERS=500             # Maximum members per group chat
MAX_FILE_SIZE=104857600           # Max upload file size in bytes (100MB)
MAX_MESSAGE_LENGTH=10000          # Max characters per message
MESSAGE_RETENTION_DAYS=365        # Message retention period
```

> **Tip for frontend devs:** For local development you only need to set `MONGODB_URI`, `JWT_SECRET`, and `JWT_REFRESH_SECRET`. All other values have sensible defaults.

---

## 5. Running Services Locally

### Option A — Docker Compose (Recommended)

Start all infrastructure services with one command:

```bash
# Start infrastructure only (no app container)
docker-compose up -d mongo1 mongo2 mongo3 redis kafka zookeeper elasticsearch
```

Verify services are running:

```bash
docker-compose ps
```

Expected output:

```
NAME                   STATUS          PORTS
dakpion-mongo1         running         0.0.0.0:27017->27017/tcp
dakpion-mongo2         running         27017/tcp
dakpion-mongo3         running         27017/tcp
dakpion-redis          running         0.0.0.0:6379->6379/tcp
dakpion-zookeeper      running         2181/tcp
dakpion-kafka          running         0.0.0.0:9092->9092/tcp
dakpion-elasticsearch  running         0.0.0.0:9200->9200/tcp
```

### Option B — Start Everything (Including Monitoring)

```bash
docker-compose up -d
```

This also starts Prometheus (`:9090`) and Grafana (`:3001`).

### Service Ports

| Service | Port | URL |
|---|---|---|
| Backend API | 3000 | http://localhost:3000 |
| MongoDB | 27017 | mongodb://localhost:27017 |
| Redis | 6379 | redis://localhost:6379 |
| Kafka | 9092 | localhost:9092 |
| Elasticsearch | 9200 | http://localhost:9200 |
| Prometheus | 9090 | http://localhost:9090 |
| Grafana | 3001 | http://localhost:3001 |

### Stopping Services

```bash
docker-compose down          # Stop and remove containers
docker-compose down -v       # Also remove data volumes (full reset)
```

### Health Checks

```bash
# MongoDB
docker exec dakpion-mongo1 mongosh --eval "rs.status().ok"

# Redis
docker exec dakpion-redis redis-cli ping

# Elasticsearch
curl http://localhost:9200/_cluster/health

# Backend
curl http://localhost:3000/health
```

---

## 6. Running the Backend Server

### Development Mode (with hot reload)

```bash
npm run dev
```

Uses **nodemon** to automatically restart the server when files in `src/` change.

### Production Mode

```bash
npm start
```

Runs `node src/server.js` directly without hot reload.

### Startup Sequence

The server connects to services in this order:

1. **MongoDB** — Primary data store (required; server will not start without it)
2. **Redis** — Cache & pub/sub (non-fatal; server starts with warning)
3. **Kafka** — Message queue (non-fatal; server starts with warning)
4. **Elasticsearch** — Search engine (non-fatal; server starts with warning)
5. **Firebase** — Push notifications (non-fatal)
6. **WebSocket** — Socket.IO server attached to HTTP server

### Available Endpoints After Startup

| Endpoint | Description |
|---|---|
| `GET /health` | Health check with dependency status |
| `GET /ready` | Kubernetes readiness probe |
| `GET /metrics` | Prometheus metrics |
| `GET /api/v1/*` | REST API routes |
| `wss://localhost:3000` | WebSocket (Socket.IO) |

---

## 7. Database Setup & Seeding

### MongoDB

MongoDB uses a 3-node replica set configured in `docker-compose.yml`. The replica set is automatically initialized via the health check on the `mongo1` container.

If you need to manually initialize the replica set:

```bash
docker exec -it dakpion-mongo1 mongosh --eval "
rs.initiate({
  _id: 'rs0',
  members: [
    { _id: 0, host: 'mongo1:27017' },
    { _id: 1, host: 'mongo2:27017' },
    { _id: 2, host: 'mongo3:27017' }
  ]
})
"
```

### Running Migrations

Mongoose schemas include indexes that are created automatically on server startup. For manual migrations:

```bash
npm run migrate
```

### Seeding Development Data

Seed the database with test users, conversations, and messages:

```bash
npm run seed
```

This creates the test users listed in [Section 10](#10-test-users) and sample conversations.

### Resetting the Database

```bash
# Drop the entire database
docker exec -it dakpion-mongo1 mongosh dakpion_chat --eval "db.dropDatabase()"

# Re-seed
npm run seed
```

---

## 8. Authentication Flow

Dakpion uses a **JWT access + refresh token pair** with automatic rotation.

### Flow Diagram

```
┌────────────┐                          ┌────────────────┐
│  Frontend  │                          │  Backend API   │
└─────┬──────┘                          └───────┬────────┘
      │                                         │
      │  1. POST /api/v1/auth/register          │
      │────────────────────────────────────────►│
      │  { username, email, password }          │
      │◄────────────────────────────────────────│
      │  { accessToken, refreshToken, user }    │
      │                                         │
      │  2. POST /api/v1/auth/login             │
      │────────────────────────────────────────►│
      │  { email, password }                    │
      │◄────────────────────────────────────────│
      │  { accessToken, refreshToken, user }    │
      │                                         │
      │  3. GET /api/v1/users/me                │
      │  Authorization: Bearer <accessToken>    │
      │────────────────────────────────────────►│
      │◄────────────────────────────────────────│
      │  { user profile }                       │
      │                                         │
      │  4. POST /api/v1/auth/refresh-token     │
      │  { refreshToken }                       │
      │────────────────────────────────────────►│
      │◄────────────────────────────────────────│
      │  { new accessToken, new refreshToken }  │
      │                                         │
      │  5. POST /api/v1/auth/logout            │
      │  Authorization: Bearer <accessToken>    │
      │  { refreshToken }                       │
      │────────────────────────────────────────►│
      │◄────────────────────────────────────────│
      │  200 OK                                 │
```

### Step-by-Step

**1. Register a new user**

```http
POST /api/v1/auth/register
Content-Type: application/json

{
  "username": "john_doe",
  "email": "john@example.com",
  "password": "SecurePass1",
  "display_name": "John Doe"
}
```

Response `201`:

```json
{
  "success": true,
  "message": "Registration successful",
  "data": {
    "accessToken": "eyJhbGciOiJIUzI1NiIs...",
    "refreshToken": "eyJhbGciOiJIUzI1NiIs...",
    "user": {
      "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
      "username": "john_doe",
      "email": "john@example.com",
      "display_name": "John Doe",
      "status": "online",
      "is_verified": false,
      "role": "user"
    }
  }
}
```

**2. Login**

```http
POST /api/v1/auth/login
Content-Type: application/json

{
  "email": "john@example.com",
  "password": "SecurePass1"
}
```

Response `200`:

```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "accessToken": "eyJhbGciOiJIUzI1NiIs...",
    "refreshToken": "eyJhbGciOiJIUzI1NiIs...",
    "user": { ... }
  }
}
```

**3. Use the access token**

Include the token in all authenticated requests:

```http
Authorization: Bearer eyJhbGciOiJIUzI1NiIs...
```

**4. Refresh when access token expires (15 minutes)**

```http
POST /api/v1/auth/refresh-token
Content-Type: application/json

{
  "refreshToken": "eyJhbGciOiJIUzI1NiIs..."
}
```

Response `200`:

```json
{
  "success": true,
  "message": "Token refreshed",
  "data": {
    "accessToken": "eyJhbGciOiJIUzI1NiIs...",
    "refreshToken": "eyJhbGciOiJIUzI1NiIs..."
  }
}
```

> **Important:** After refreshing, the old refresh token is invalidated. Always store the new pair.

**5. Logout**

```http
POST /api/v1/auth/logout
Authorization: Bearer <accessToken>
Content-Type: application/json

{
  "refreshToken": "eyJhbGciOiJIUzI1NiIs..."
}
```

### Token Summary

| Token | Lifetime | Storage Recommendation |
|---|---|---|
| Access Token | 15 minutes | Memory / short-lived storage |
| Refresh Token | 7 days | Secure HTTP-only cookie or encrypted storage |

### Account Locking

After **5 consecutive failed login attempts**, the account is locked for **30 minutes**. The API returns:

```json
{
  "success": false,
  "message": "Account locked due to too many failed attempts",
  "errorCode": "UNAUTHORIZED"
}
```

---

## 9. Error Handling

All API responses follow a consistent format.

### Success Response

```json
{
  "success": true,
  "message": "Operation description",
  "data": { ... }
}
```

### Error Response

```json
{
  "success": false,
  "message": "Human-readable error description",
  "errorCode": "MACHINE_READABLE_CODE"
}
```

### Error Codes Reference

| HTTP Status | Error Code | Description |
|---|---|---|
| `400` | `BAD_REQUEST` | Invalid request body or parameters |
| `400` | `VALIDATION_ERROR` | express-validator validation failed |
| `400` | `INVALID_ID` | Malformed MongoDB ObjectId |
| `401` | `UNAUTHORIZED` | Missing or invalid authentication |
| `401` | `INVALID_TOKEN` | JWT signature verification failed |
| `401` | `TOKEN_EXPIRED` | JWT access token has expired |
| `403` | `FORBIDDEN` | Authenticated but insufficient permissions |
| `404` | `NOT_FOUND` | Requested resource does not exist |
| `404` | `ROUTE_NOT_FOUND` | API route not found |
| `409` | `CONFLICT` | Resource already exists (e.g., duplicate email) |
| `409` | `DUPLICATE_KEY` | MongoDB unique constraint violation |
| `429` | `RATE_LIMITED` | General API rate limit exceeded (100 req/15 min) |
| `429` | `AUTH_RATE_LIMITED` | Auth endpoint rate limit (10 req/15 min) |
| `429` | `MESSAGE_RATE_LIMITED` | Message sending rate limit (60 req/min) |
| `429` | `UPLOAD_RATE_LIMITED` | Upload rate limit (50 req/hour) |
| `500` | `INTERNAL_ERROR` | Unexpected server error |

### Rate Limits

| Scope | Limit | Window |
|---|---|---|
| General API | 100 requests | 15 minutes |
| Authentication (login/register) | 10 requests | 15 minutes |
| Message sending | 60 requests | 1 minute |
| File uploads | 50 requests | 1 hour |

Rate limit headers are included in responses:

```
RateLimit-Limit: 100
RateLimit-Remaining: 95
RateLimit-Reset: 1710000000
```

---

## 10. Test Users

After running `npm run seed`, the following test accounts are available:

| # | Username | Email | Password | Role |
|---|---|---|---|---|
| 1 | `alice_dev` | `alice@example.com` | `Password1` | user |
| 2 | `bob_dev` | `bob@example.com` | `Password1` | user |
| 3 | `charlie_dev` | `charlie@example.com` | `Password1` | user |
| 4 | `diana_dev` | `diana@example.com` | `Password1` | user |
| 5 | `admin_user` | `admin@example.com` | `AdminPass1` | admin |

> Seed also creates a private conversation between Alice and Bob, a group chat "Dev Team" with all users, and sample messages.

---

## 11. API Versioning Strategy

All API endpoints are prefixed with a version:

```
/api/v1/auth/login
/api/v1/users/me
/api/v1/conversations
```

**Rules:**

- The current version is **`v1`** (set via `API_VERSION` env var).
- Breaking changes will be introduced under a new version (`/api/v2/...`).
- Previous versions will be maintained for a deprecation period (minimum 6 months).
- Non-breaking additions (new fields, new endpoints) are added to the current version.
- The `API-Version` response header indicates the version serving the request.

---

## 12. Development Workflow

### Recommended Daily Workflow

```
1. git pull origin develop          # Get latest code
2. npm install                      # Install any new dependencies
3. docker-compose up -d <services>  # Ensure infra is running
4. npm run dev                      # Start backend with hot reload
5. Test APIs via Postman            # See docs/postman/ for collection
6. Connect frontend to localhost:3000
```

### Branch Strategy

| Branch | Purpose |
|---|---|
| `main` | Production-ready code |
| `develop` | Integration branch |
| `feature/*` | New feature branches |
| `fix/*` | Bug fix branches |

### Scripts Reference

| Command | Description |
|---|---|
| `npm run dev` | Start with nodemon (hot reload) |
| `npm start` | Start in production mode |
| `npm test` | Run all tests with coverage |
| `npm run test:unit` | Run unit tests only |
| `npm run test:integration` | Run integration tests |
| `npm run test:e2e` | Run end-to-end tests |
| `npm run lint` | Check code with ESLint |
| `npm run lint:fix` | Auto-fix lint issues |
| `npm run migrate` | Run database migrations |
| `npm run seed` | Seed development data |
| `npm run docker:up` | Start all Docker services |
| `npm run docker:down` | Stop all Docker services |
| `npm run docker:build` | Build Docker image |

---

## 13. Debugging Guide

### Database Connection Issues

**Symptom:** `Failed to connect to MongoDB` on startup.

**Solutions:**
1. Check MongoDB is running: `docker-compose ps mongo1`
2. Verify connection string in `.env`: `MONGODB_URI=mongodb://localhost:27017/dakpion_chat`
3. Check replica set status:
   ```bash
   docker exec -it dakpion-mongo1 mongosh --eval "rs.status()"
   ```
4. If using Docker, ensure the replica set is initialized (the health check handles this, but it may take up to 30 seconds on first start).

### Redis Connection Errors

**Symptom:** `Redis main error: connect ECONNREFUSED`

**Solutions:**
1. Check Redis is running: `docker exec dakpion-redis redis-cli ping` (should return `PONG`)
2. Verify `REDIS_HOST` and `REDIS_PORT` in `.env`
3. Redis is non-fatal — the server will start but presence/caching features may be degraded.

### WebSocket Connection Failures

**Symptom:** Frontend cannot connect to Socket.IO.

**Solutions:**
1. Ensure CORS origin is correct: `CORS_ORIGIN=http://localhost:3001` must match your frontend URL.
2. Check that you pass the JWT token correctly:
   ```js
   const socket = io('http://localhost:3000', {
     auth: { token: accessToken }
   });
   ```
3. Verify the access token is valid and not expired.
4. Check browser console for `websocket` or `polling` transport errors.
5. If behind a proxy, ensure WebSocket upgrade headers are forwarded.

### Authentication Errors

**Symptom:** `401 Unauthorized` on all requests.

**Solutions:**
1. Verify the `Authorization` header format: `Bearer <token>` (with a space after "Bearer").
2. Check token expiration — access tokens last only 15 minutes.
3. Refresh the token using `POST /api/v1/auth/refresh-token`.
4. Verify `JWT_SECRET` in `.env` matches what was used to sign the token.
5. If account is locked after too many failed logins, wait 30 minutes.

### Kafka Connection Issues

**Symptom:** `Kafka connection failed (non-fatal)` warning on startup.

**Solutions:**
1. Kafka/Zookeeper takes time to start. Wait 30-60 seconds after `docker-compose up`.
2. Check status: `docker-compose logs kafka`
3. Kafka is non-fatal — messaging functionality degrades but the API server still works.

### Elasticsearch Connection Issues

**Symptom:** Search endpoints return errors.

**Solutions:**
1. Check ES is running: `curl http://localhost:9200`
2. Elasticsearch needs a few seconds to start. Verify with: `curl http://localhost:9200/_cluster/health`
3. Elasticsearch is non-fatal — search features are unavailable but all other APIs work.

### General Debugging Tips

- Set `LOG_LEVEL=debug` in `.env` for verbose logging.
- Check `logs/` directory for file-based logs in production mode.
- Use the health endpoint: `GET /health` returns dependency status.
- Attach a debugger:
  ```bash
  node --inspect src/server.js
  ```
  Then open `chrome://inspect` in Chrome.

---

## 14. Testing Instructions

### Run All Tests

```bash
npm test
```

Runs Jest with coverage report and outputs to the `coverage/` directory.

### Unit Tests

```bash
npm run test:unit
```

Tests individual services, repositories, and utility functions in isolation. No external services required.

### Integration Tests

```bash
npm run test:integration
```

Requires MongoDB and Redis running. Uses a separate test database (`MONGODB_URI_TEST`).

### End-to-End Tests

```bash
npm run test:e2e
```

Spins up the full server and tests complete request flows including WebSocket connections.

### Code Coverage

After running tests, open the HTML coverage report:

```
coverage/lcov-report/index.html
```

### Writing Tests

Test files are located in:

```
src/tests/
├── unit/           # Unit tests (*.test.js)
├── integration/    # Integration tests (*.test.js)
└── e2e/            # End-to-end tests (*.test.js)
```

Example test:

```js
const request = require('supertest');
const app = require('../../app');

describe('POST /api/v1/auth/login', () => {
  it('should return tokens for valid credentials', async () => {
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'alice@example.com', password: 'Password1' });

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.accessToken).toBeDefined();
    expect(res.body.data.refreshToken).toBeDefined();
  });

  it('should return 401 for invalid password', async () => {
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'alice@example.com', password: 'WrongPassword' });

    expect(res.status).toBe(401);
    expect(res.body.success).toBe(false);
  });
});
```
