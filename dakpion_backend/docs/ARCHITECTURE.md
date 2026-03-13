# Dakpion Chat Application — Backend Architecture

## Table of Contents

1. [System Overview](#system-overview)
2. [Architecture Diagram](#architecture-diagram)
3. [Technology Stack](#technology-stack)
4. [Project Structure](#project-structure)
5. [Database Schema](#database-schema)
6. [API Endpoints](#api-endpoints)
7. [WebSocket Events](#websocket-events)
8. [Message Queue Flow](#message-queue-flow)
9. [Authentication & Security](#authentication--security)
10. [Deployment Architecture](#deployment-architecture)
11. [Monitoring & Observability](#monitoring--observability)
12. [Getting Started](#getting-started)

---

## System Overview

Dakpion is a production-grade, real-time chat application backend built with Node.js and Express. It supports:

- **Real-time messaging** via Socket.IO with Redis adapter for horizontal scaling
- **Private & group conversations** with role-based permissions
- **Media sharing** via AWS S3 presigned URLs with thumbnail generation
- **Full-text search** via Elasticsearch
- **Push notifications** via Firebase Cloud Messaging
- **Presence tracking** (online/offline/away/typing) via Redis
- **Message delivery/read receipts** with per-user tracking
- **Moderation & reporting** with automated actions
- **Analytics dashboard** with DAU, message counts, and trend data

---

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                         CLIENT APPLICATIONS                         │
│              (Mobile / Web / Desktop)                                │
└──────────────┬──────────────────────────┬───────────────────────────┘
               │ HTTPS/WSS               │ HTTPS
               ▼                         ▼
┌──────────────────────────┐  ┌──────────────────────────┐
│   NGINX Ingress / LB     │  │    CDN (CloudFront)      │
│   (SSL, Rate Limiting,   │  │    (Static Assets)       │
│    Sticky Sessions)       │  └──────────────────────────┘
└──────────────┬───────────┘
               ▼
┌──────────────────────────────────────────────────────────────────┐
│                    DAKPION BACKEND (Node.js)                      │
│  ┌──────────┐ ┌──────────┐ ┌───────────┐ ┌──────────────────┐   │
│  │ REST API │ │ WebSocket│ │ Middleware │ │ Background Jobs  │   │
│  │ Express  │ │ Socket.IO│ │ Auth/Rate  │ │ Kafka Consumers  │   │
│  │ Routes   │ │ Handlers │ │ Limiter    │ │                  │   │
│  └────┬─────┘ └────┬─────┘ └───────────┘ └────────┬─────────┘   │
│       │             │                              │              │
│  ┌────▼─────────────▼──────────────────────────────▼───────────┐ │
│  │                    SERVICE LAYER                              │ │
│  │  Auth │ Chat │ Group │ Presence │ Notification │ Media │ ... │ │
│  └────────────────────────┬─────────────────────────────────────┘ │
│                           │                                       │
│  ┌────────────────────────▼─────────────────────────────────────┐ │
│  │                  REPOSITORY LAYER                             │ │
│  │  UserRepo │ ConversationRepo │ MessageRepo │ MediaRepo │ ... │ │
│  └──────────────────────────────────────────────────────────────┘ │
└──────┬──────────┬──────────┬──────────┬──────────┬───────────────┘
       │          │          │          │          │
       ▼          ▼          ▼          ▼          ▼
┌──────────┐ ┌────────┐ ┌────────┐ ┌─────────┐ ┌──────┐
│ MongoDB  │ │ Redis  │ │ Kafka  │ │Elastic- │ │ AWS  │
│ Replica  │ │ Cluster│ │ Broker │ │ search  │ │ S3   │
│ Set      │ │        │ │        │ │         │ │      │
└──────────┘ └────────┘ └────────┘ └─────────┘ └──────┘
```

---

## Technology Stack

| Component         | Technology                  | Purpose                          |
|-------------------|-----------------------------|----------------------------------|
| Runtime           | Node.js 20+                | Application runtime              |
| Framework         | Express 4.18               | HTTP server & routing            |
| Real-time         | Socket.IO 4.7              | WebSocket communication          |
| Database          | MongoDB 7 (Mongoose 8.1)   | Primary data store               |
| Cache/Pub-Sub     | Redis 7 (ioredis 5.3)      | Caching, sessions, presence      |
| Message Queue     | Apache Kafka (KafkaJS 2.2) | Async event processing           |
| Search Engine     | Elasticsearch 8.12         | Full-text search                 |
| Object Storage    | AWS S3                     | Media file storage               |
| Push Notifications| Firebase Admin SDK 12      | Mobile push notifications        |
| Image Processing  | Sharp 0.33                 | Thumbnail generation             |
| Monitoring        | Prometheus + Grafana       | Metrics & dashboards             |
| Logging           | Winston 3.11               | Structured logging               |
| Containerization  | Docker + Kubernetes        | Deployment & orchestration       |

---

## Project Structure

```
dakpion_backend/
├── .github/workflows/          # CI/CD pipelines
│   └── ci-cd.yml
├── docker/                     # Monitoring configs
│   ├── prometheus.yml
│   ├── alerts.yml
│   └── grafana-dashboard.json
├── docs/                       # Documentation
│   └── ARCHITECTURE.md
├── k8s/                        # Kubernetes manifests
│   ├── namespace.yaml
│   ├── configmap.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── hpa.yaml
│   └── pdb.yaml
├── scripts/                    # Utility scripts
├── src/
│   ├── config/                 # Configuration modules
│   │   ├── index.js            # Master config (env vars)
│   │   ├── database.js         # MongoDB connection
│   │   ├── redis.js            # Redis clients (main/pub/sub)
│   │   ├── kafka.js            # Kafka producer/consumer/admin
│   │   └── elasticsearch.js    # Elasticsearch client & indices
│   ├── controllers/            # Request handlers
│   │   ├── authController.js
│   │   ├── userController.js
│   │   ├── chatController.js
│   │   ├── groupController.js
│   │   ├── mediaController.js
│   │   ├── notificationController.js
│   │   ├── searchController.js
│   │   └── adminController.js
│   ├── middlewares/
│   │   ├── auth.js             # JWT authentication
│   │   ├── errorHandler.js     # Global error handler
│   │   ├── rateLimiter.js      # Rate limiting rules
│   │   └── validators.js       # express-validator chains
│   ├── models/                 # Mongoose schemas
│   │   ├── User.js
│   │   ├── Conversation.js
│   │   ├── Message.js
│   │   ├── Media.js
│   │   ├── Notification.js
│   │   ├── Report.js
│   │   └── index.js
│   ├── queues/
│   │   ├── consumers/
│   │   │   └── MessageConsumer.js
│   │   └── producers/
│   │       └── MessageProducer.js
│   ├── repositories/           # Data access layer
│   │   ├── BaseRepository.js
│   │   ├── UserRepository.js
│   │   ├── ConversationRepository.js
│   │   ├── MessageRepository.js
│   │   ├── MediaRepository.js
│   │   ├── NotificationRepository.js
│   │   └── ReportRepository.js
│   ├── routes/                 # API route definitions
│   │   ├── index.js
│   │   ├── auth.js
│   │   ├── users.js
│   │   ├── conversations.js
│   │   ├── groups.js
│   │   ├── media.js
│   │   ├── notifications.js
│   │   ├── search.js
│   │   └── admin.js
│   ├── services/               # Business logic
│   │   ├── AuthService.js
│   │   ├── UserService.js
│   │   ├── ChatService.js
│   │   ├── GroupService.js
│   │   ├── PresenceService.js
│   │   ├── NotificationService.js
│   │   ├── MediaService.js
│   │   ├── SearchService.js
│   │   ├── ModerationService.js
│   │   └── AnalyticsService.js
│   ├── utils/
│   │   ├── logger.js           # Winston logger
│   │   ├── errors.js           # Custom error classes
│   │   ├── helpers.js          # Utility functions
│   │   └── metrics.js          # Prometheus metrics
│   ├── websocket/
│   │   ├── WebSocketServer.js  # Socket.IO setup
│   │   └── SocketHandlers.js   # Event handlers
│   ├── app.js                  # Express application
│   └── server.js               # Server entry point
├── .env.example
├── .gitignore
├── docker-compose.yml
├── Dockerfile
└── package.json
```

---

## Database Schema

### User

| Field          | Type     | Description                         |
|----------------|----------|-------------------------------------|
| username       | String   | Unique, 3-30 chars                  |
| email          | String   | Unique, lowercase                   |
| password       | String   | bcrypt hashed                       |
| display_name   | String   | Public display name                 |
| avatar_url     | String   | Profile picture URL                 |
| bio            | String   | User bio (max 500 chars)            |
| status         | Enum     | online/offline/away/busy/invisible  |
| last_seen      | Date     | Last activity timestamp             |
| is_verified    | Boolean  | Email verification status           |
| role           | Enum     | user/moderator/admin                |
| devices[]      | Array    | FCM tokens, device info, platform   |
| settings       | Object   | notification/privacy/theme prefs    |
| blocked_users  | [ObjectId]| Blocked user references            |
| refresh_tokens | Array    | JWT refresh token tracking          |

### Conversation

| Field         | Type     | Description                          |
|---------------|----------|--------------------------------------|
| type          | Enum     | private/group                        |
| participants[]| Array    | {user, role, joined_at, unread_count}|
| group_info    | Object   | name, description, avatar, settings  |
| last_message  | Object   | Denormalized last message cache      |
| pinned_messages| [ObjectId]| Pinned message references           |
| is_archived   | Boolean  | Archive status                       |

### Message

| Field            | Type     | Description                        |
|------------------|----------|------------------------------------|
| conversation     | ObjectId | Parent conversation                |
| sender           | ObjectId | Message author                     |
| type             | Enum     | text/image/video/audio/file/...    |
| content          | String   | Message body (encrypted ready)     |
| sequence_number  | Number   | Ordering within conversation       |
| client_message_id| String   | Client-side deduplication ID       |
| delivery_status[]| Array    | {user, status, timestamp} per user |
| reactions[]      | Array    | {user, emoji, timestamp}           |
| reply_to         | ObjectId | Thread/reply reference             |
| forwarded_from   | ObjectId | Forward origin message             |
| mentions[]       | [ObjectId]| Mentioned user IDs                |
| media            | ObjectId | Attached media reference           |
| is_edited        | Boolean  | Edit flag                          |
| deleted_for      | [ObjectId]| Soft delete per user              |
| deleted_for_everyone | Boolean | Global soft delete              |

### Media

| Field          | Type     | Description                          |
|----------------|----------|--------------------------------------|
| uploader       | ObjectId | Uploading user                       |
| conversation   | ObjectId | Parent conversation                  |
| file_name      | String   | Original filename                    |
| mime_type      | String   | File MIME type                       |
| size           | Number   | File size in bytes                   |
| s3_key         | String   | S3 object key                        |
| s3_bucket      | String   | S3 bucket name                       |
| thumbnail      | Object   | {s3_key, width, height}              |
| duration       | Number   | Audio/video duration                 |
| dimensions     | Object   | {width, height} for images/video     |

---

## API Endpoints

### Authentication

| Method | Endpoint                    | Description           |
|--------|-----------------------------|-----------------------|
| POST   | /api/v1/auth/register       | Register new user     |
| POST   | /api/v1/auth/login          | Login                 |
| POST   | /api/v1/auth/refresh-token  | Refresh JWT pair      |
| POST   | /api/v1/auth/logout         | Logout                |
| GET    | /api/v1/auth/verify-email/:token | Verify email     |
| POST   | /api/v1/auth/forgot-password| Request password reset|
| POST   | /api/v1/auth/reset-password/:token | Reset password |

### Users

| Method | Endpoint                    | Description           |
|--------|-----------------------------|-----------------------|
| GET    | /api/v1/users/me            | Get current user      |
| PUT    | /api/v1/users/me            | Update profile        |
| GET    | /api/v1/users/:id           | Get user by ID        |
| PUT    | /api/v1/users/me/settings   | Update settings       |
| POST   | /api/v1/users/block/:userId | Block a user          |
| DELETE | /api/v1/users/block/:userId | Unblock a user        |

### Conversations

| Method | Endpoint                                      | Description           |
|--------|-----------------------------------------------|-----------------------|
| GET    | /api/v1/conversations                         | List conversations    |
| POST   | /api/v1/conversations/private                 | Get/create private    |
| GET    | /api/v1/conversations/:id                     | Get conversation      |
| GET    | /api/v1/conversations/:id/messages            | Get messages (cursor) |
| POST   | /api/v1/conversations/:id/messages            | Send message          |
| PUT    | /api/v1/conversations/:id/messages/:messageId | Edit message          |
| DELETE | /api/v1/conversations/:id/messages/:messageId | Delete message        |
| POST   | /api/v1/conversations/:id/messages/:messageId/react | Add reaction   |
| POST   | /api/v1/conversations/:id/read                | Mark as read          |
| POST   | /api/v1/conversations/:id/pin/:messageId      | Pin message           |
| DELETE | /api/v1/conversations/:id/pin/:messageId      | Unpin message         |
| PUT    | /api/v1/conversations/:id/mute                | Mute conversation     |

### Groups

| Method | Endpoint                               | Description               |
|--------|----------------------------------------|---------------------------|
| POST   | /api/v1/groups                         | Create group              |
| PUT    | /api/v1/groups/:id                     | Update group info         |
| POST   | /api/v1/groups/:id/members             | Add members               |
| DELETE | /api/v1/groups/:id/members/:userId     | Remove member             |
| POST   | /api/v1/groups/:id/leave               | Leave group               |
| POST   | /api/v1/groups/:id/admins/:userId      | Promote to admin          |
| DELETE | /api/v1/groups/:id/admins/:userId      | Demote from admin         |

### Media

| Method | Endpoint                    | Description              |
|--------|-----------------------------|--------------------------|
| POST   | /api/v1/media/upload-url    | Get presigned upload URL |
| POST   | /api/v1/media/confirm       | Confirm upload           |
| GET    | /api/v1/media/:id/download  | Get download URL         |
| DELETE | /api/v1/media/:id           | Delete media             |

### Search

| Method | Endpoint              | Description           |
|--------|-----------------------|-----------------------|
| GET    | /api/v1/search/messages | Search messages      |
| GET    | /api/v1/search/users    | Search users         |
| GET    | /api/v1/search/groups   | Search groups        |

### Notifications

| Method | Endpoint                         | Description           |
|--------|----------------------------------|-----------------------|
| GET    | /api/v1/notifications            | List notifications    |
| PUT    | /api/v1/notifications/:id/read   | Mark as read          |
| PUT    | /api/v1/notifications/read-all   | Mark all as read      |

### Admin

| Method | Endpoint                              | Description           |
|--------|---------------------------------------|-----------------------|
| GET    | /api/v1/admin/dashboard               | Analytics dashboard   |
| GET    | /api/v1/admin/reports                 | List reports          |
| PUT    | /api/v1/admin/reports/:id/review      | Review report         |
| POST   | /api/v1/admin/users/:id/ban           | Ban user              |
| POST   | /api/v1/admin/users/:id/unban         | Unban user            |

### Health

| Method | Endpoint   | Description                  |
|--------|------------|------------------------------|
| GET    | /health    | Basic health check           |
| GET    | /ready     | Readiness (all deps healthy) |
| GET    | /metrics   | Prometheus metrics           |

---

## WebSocket Events

### Client → Server

| Event              | Payload                                           | Description               |
|--------------------|---------------------------------------------------|---------------------------|
| message:send       | {conversationId, content, type, clientMessageId, replyTo} | Send a message    |
| message:delivered  | {messageId, conversationId}                       | Confirm delivery          |
| message:read       | {conversationId}                                  | Mark conversation read    |
| message:edit       | {messageId, conversationId, content}              | Edit a message            |
| message:delete     | {messageId, conversationId, forEveryone}          | Delete a message          |
| message:react      | {messageId, conversationId, emoji}                | React to message          |
| typing:start       | {conversationId}                                  | Start typing indicator    |
| typing:stop        | {conversationId}                                  | Stop typing indicator     |
| presence:away      | —                                                 | Set status to away        |
| presence:get       | {userIds}                                         | Get users' presence       |
| conversation:join  | {conversationId}                                  | Join conversation room    |
| conversation:leave | {conversationId}                                  | Leave conversation room   |

### Server → Client

| Event                   | Payload                                  | Description               |
|-------------------------|------------------------------------------|---------------------------|
| message:new             | {message object}                         | New message received      |
| message:delivered       | {messageId, conversationId, userId}      | Delivery confirmation     |
| message:read            | {conversationId, userId, readAt}         | Read receipt              |
| message:edited          | {messageId, conversationId, content}     | Message was edited        |
| message:deleted         | {messageId, conversationId}              | Message was deleted       |
| message:reaction        | {messageId, conversationId, userId, emoji}| Reaction added           |
| typing:start            | {conversationId, userId}                 | User is typing            |
| typing:stop             | {conversationId, userId}                 | User stopped typing       |
| presence:update         | {userId, status, lastSeen}               | Presence change           |
| presence:status         | {presences: {userId: status}}            | Bulk presence response    |
| message:pending         | [{messages}]                             | Pending messages on login |
| error                   | {message}                                | Error notification        |

---

## Message Queue Flow

### Kafka Topics

| Topic                | Partitions | Purpose                      |
|----------------------|------------|------------------------------|
| chat.messages        | 12         | Message indexing & processing|
| chat.notifications   | 12         | Push notification delivery   |
| chat.presence        | 12         | Presence event processing    |
| chat.analytics       | 12         | Analytics event collection   |
| chat.media           | 12         | Media processing pipeline    |
| chat.moderation      | 12         | Content moderation queue     |
| chat.dead-letter     | 6          | Failed message storage       |

### Flow

```
Message Sent
    │
    ├──► Kafka: chat.messages ──► Consumer ──► Elasticsearch Indexing
    │
    ├──► Kafka: chat.notifications ──► Consumer ──► Firebase FCM Push
    │
    ├──► Kafka: chat.analytics ──► Consumer ──► Analytics Aggregation
    │
    └──► Kafka: chat.moderation ──► Consumer ──► Spam/Content Check
                                                    │
                                                    └──► chat.dead-letter (on failure)
```

---

## Authentication & Security

### JWT Token Strategy

- **Access Token**: Short-lived (15 minutes), used for API authentication
- **Refresh Token**: Long-lived (7 days), stored in DB for rotation
- **Token Rotation**: Each refresh generates a new pair, old refresh token invalidated
- **WebSocket Auth**: JWT verified on connection handshake via Socket.IO middleware

### Security Measures

| Measure                  | Implementation                                  |
|--------------------------|------------------------------------------------|
| Password Hashing         | bcryptjs (12 salt rounds)                      |
| Rate Limiting            | express-rate-limit (API: 100/15m, Auth: 10/15m)|
| Input Validation         | express-validator on all endpoints              |
| NoSQL Injection          | express-mongo-sanitize                         |
| XSS Protection           | helmet headers                                  |
| HPP Protection           | hpp middleware                                   |
| CORS                     | Configurable origins                            |
| Account Locking          | Auto-lock after 5 failed login attempts (30min)|
| Request Sanitization     | Input sanitization on all user-provided fields  |

---

## Deployment Architecture

### Docker Compose (Development)

```bash
docker-compose up -d
```

Services: App, MongoDB (3-node replica set), Redis, Kafka + Zookeeper, Elasticsearch, Prometheus, Grafana

### Kubernetes (Production)

```bash
kubectl apply -f k8s/
```

Features:
- **3 replicas** with rolling update strategy (zero-downtime)
- **HPA**: Auto-scales 3–20 pods based on CPU (70%) and memory (80%)
- **PDB**: Minimum 2 pods always available
- **Ingress**: NGINX with WebSocket support, sticky sessions, TLS via cert-manager
- **Probes**: Startup, liveness, and readiness probes
- **Anti-affinity**: Pods spread across nodes

### CI/CD Pipeline

GitHub Actions workflow:
1. **Lint** → ESLint code quality check
2. **Unit Tests** → Isolated tests
3. **Integration Tests** → With MongoDB & Redis services
4. **Security Audit** → npm audit
5. **Build** → Docker image build & push to GHCR
6. **Deploy Staging** → Auto-deploy on `develop` branch
7. **Deploy Production** → Auto-deploy on `main` branch (requires approval)

---

## Monitoring & Observability

### Metrics (Prometheus)

- HTTP request duration (histogram by method/route/status)
- HTTP request count (counter by method/route/status)
- WebSocket active connections (gauge)
- Messages processed (counter by type)
- Kafka messages (counter by topic/action)

### Alerts

- High error rate (>5% for 5 minutes)
- High response time (p95 > 2s for 5 minutes)
- High WebSocket connections (>50k)
- Instance down (>1 minute)
- High memory usage (>900MB)
- Kafka consumer lag (>10k messages)
- Redis memory (>90%)

### Logging

- Structured JSON logs via Winston
- Log levels: error, warn, info, http, debug
- Console + file transports (with daily rotation in production)
- Request/response logging via Morgan integration

### Grafana Dashboard

Pre-configured dashboard with panels for:
- Request rate, response time (p95), error rate
- WebSocket connections, messages processed
- Kafka throughput, memory usage

---

## Getting Started

### Prerequisites

- Node.js 20+
- Docker & Docker Compose
- (Optional) kubectl for Kubernetes deployment

### Development Setup

```bash
# Clone and install
cd dakpion_backend
npm install

# Configure environment
cp .env.example .env
# Edit .env with your settings

# Start infrastructure
docker-compose up -d mongo1 mongo2 mongo3 redis kafka zookeeper elasticsearch

# Start development server
npm run dev
```

### Environment Variables

See `.env.example` for the complete list. Key variables:

| Variable           | Description                    | Default           |
|--------------------|--------------------------------|--------------------|
| PORT               | Server port                    | 3000               |
| MONGODB_URI        | MongoDB connection string      | —                  |
| REDIS_HOST         | Redis hostname                 | localhost          |
| KAFKA_BROKERS      | Kafka broker addresses         | localhost:9092     |
| JWT_SECRET         | Access token signing key       | —                  |
| JWT_REFRESH_SECRET | Refresh token signing key      | —                  |
| AWS_S3_BUCKET      | S3 bucket for media            | —                  |
| ELASTICSEARCH_NODE | Elasticsearch URL              | http://localhost:9200 |

### Running Tests

```bash
npm run test          # All tests
npm run test:unit     # Unit tests only
npm run test:integration  # Integration tests
npm run test:e2e      # End-to-end tests
```
