# Dakpion Chat Backend — REST API Reference

> Base URL: `http://localhost:3000/api/v1`

All authenticated endpoints require the header:

```
Authorization: Bearer <accessToken>
```

---

## Table of Contents

1. [Authentication](#1-authentication)
2. [Users](#2-users)
3. [Conversations](#3-conversations)
4. [Messages](#4-messages)
5. [Groups](#5-groups)
6. [Media](#6-media)
7. [Notifications](#7-notifications)
8. [Search](#8-search)
9. [Admin & Moderation](#9-admin--moderation)
10. [Health & Metrics](#10-health--metrics)

---

## 1. Authentication

### POST /auth/register

Register a new user account.

**Rate Limit:** 10 requests / 15 minutes

**Request Body:**

| Field | Type | Required | Validation |
|---|---|---|---|
| `username` | string | Yes | 3–30 chars, alphanumeric + underscores |
| `email` | string | Yes | Valid email |
| `password` | string | Yes | Min 8 chars, must contain uppercase, lowercase, and number |
| `display_name` | string | No | Max 50 chars |
| `phone` | string | No | Valid mobile phone |

**Example Request:**

```http
POST /api/v1/auth/register
Content-Type: application/json

{
  "username": "jane_doe",
  "email": "jane@example.com",
  "password": "MySecure1",
  "display_name": "Jane Doe"
}
```

**Response `201`:**

```json
{
  "success": true,
  "message": "Registration successful",
  "data": {
    "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "user": {
      "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
      "username": "jane_doe",
      "email": "jane@example.com",
      "display_name": "Jane Doe",
      "status": "online",
      "is_verified": false,
      "role": "user",
      "createdAt": "2026-03-13T10:00:00.000Z"
    }
  }
}
```

**Errors:**

| Status | Code | Cause |
|---|---|---|
| `400` | `BAD_REQUEST` | Validation failed (weak password, invalid email, etc.) |
| `409` | `CONFLICT` | Email or username already taken |
| `429` | `AUTH_RATE_LIMITED` | Too many registration attempts |

---

### POST /auth/login

Authenticate and receive JWT token pair.

**Rate Limit:** 10 requests / 15 minutes

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `email` | string | Yes |
| `password` | string | Yes |

**Example Request:**

```http
POST /api/v1/auth/login
Content-Type: application/json

{
  "email": "jane@example.com",
  "password": "MySecure1"
}
```

**Response `200`:**

```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "accessToken": "eyJhbGciOiJIUzI1NiIs...",
    "refreshToken": "eyJhbGciOiJIUzI1NiIs...",
    "user": {
      "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
      "username": "jane_doe",
      "email": "jane@example.com",
      "display_name": "Jane Doe",
      "status": "online",
      "role": "user"
    }
  }
}
```

**Errors:**

| Status | Code | Cause |
|---|---|---|
| `400` | `BAD_REQUEST` | Missing email or password |
| `401` | `UNAUTHORIZED` | Invalid credentials or account locked |
| `429` | `AUTH_RATE_LIMITED` | Too many login attempts |

---

### POST /auth/refresh-token

Exchange a valid refresh token for a new token pair. The old refresh token is invalidated.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `refreshToken` | string | Yes |

**Example Request:**

```http
POST /api/v1/auth/refresh-token
Content-Type: application/json

{
  "refreshToken": "eyJhbGciOiJIUzI1NiIs..."
}
```

**Response `200`:**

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

**Errors:**

| Status | Code | Cause |
|---|---|---|
| `401` | `UNAUTHORIZED` | Invalid or already-used refresh token |

---

### POST /auth/logout

🔒 **Requires Authentication**

Invalidate the provided refresh token.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `refreshToken` | string | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Logged out successfully"
}
```

---

### POST /auth/logout-all

🔒 **Requires Authentication**

Invalidate all refresh tokens for the current user (logs out from all devices).

**Response `200`:**

```json
{
  "success": true,
  "message": "Logged out from all devices"
}
```

---

### POST /auth/verify-email

🔒 **Requires Authentication**

Verify the user's email with a verification code.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `code` | string | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Email verified"
}
```

---

### POST /auth/forgot-password

Request a password reset. Returns a success message regardless of whether the email exists (prevents email enumeration).

**Rate Limit:** 10 requests / 15 minutes

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `email` | string | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "If email exists, reset link has been sent"
}
```

---

### POST /auth/reset-password

Reset password using a reset token.

**Rate Limit:** 10 requests / 15 minutes

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `token` | string | Yes |
| `password` | string | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Password reset successful"
}
```

---

## 2. Users

> All endpoints require authentication.

### GET /users/me

Get the current authenticated user's profile.

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
    "username": "jane_doe",
    "email": "jane@example.com",
    "display_name": "Jane Doe",
    "avatar_url": null,
    "bio": "",
    "status": "online",
    "last_seen": "2026-03-13T10:00:00.000Z",
    "is_verified": true,
    "role": "user",
    "settings": {
      "notifications": true,
      "privacy": { ... },
      "theme": "light"
    },
    "blocked_users": [],
    "createdAt": "2026-03-10T08:00:00.000Z"
  }
}
```

---

### PUT /users/me

Update the current user's profile.

**Request Body** (all fields optional):

| Field | Type | Description |
|---|---|---|
| `display_name` | string | Public display name |
| `avatar_url` | string | Profile picture URL |
| `bio` | string | User bio (max 500 chars) |
| `phone` | string | Phone number |
| `settings` | object | Notification/privacy preferences |

**Example Request:**

```http
PUT /api/v1/users/me
Authorization: Bearer <token>
Content-Type: application/json

{
  "display_name": "Jane D.",
  "bio": "Software engineer"
}
```

**Response `200`:**

```json
{
  "success": true,
  "message": "Profile updated",
  "data": { ... }
}
```

---

### PUT /users/me/password

Change the current user's password.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `current_password` | string | Yes |
| `new_password` | string | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Password changed"
}
```

---

### GET /users/me/devices

Get all registered devices for the current user.

**Response `200`:**

```json
{
  "success": true,
  "data": [
    {
      "device_id": "abc-123",
      "device_name": "Chrome on Windows",
      "platform": "web",
      "last_active": "2026-03-13T09:00:00.000Z"
    }
  ]
}
```

---

### GET /users/search?q={query}

Search for users by username or display name.

**Query Parameters:**

| Param | Type | Required | Default |
|---|---|---|---|
| `q` | string | Yes | — |
| `limit` | integer | No | 20 |

**Example:** `GET /api/v1/users/search?q=jane&limit=10`

**Response `200`:**

```json
{
  "success": true,
  "data": [
    {
      "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
      "username": "jane_doe",
      "display_name": "Jane Doe",
      "avatar_url": null,
      "status": "online"
    }
  ]
}
```

---

### GET /users?page=1&limit=20

List users with pagination.

**Query Parameters:**

| Param | Type | Default | Max |
|---|---|---|---|
| `page` | integer | 1 | — |
| `limit` | integer | 20 | 100 |

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "docs": [ ... ],
    "total": 150,
    "page": 1,
    "limit": 20,
    "totalPages": 8,
    "hasNextPage": true,
    "hasPrevPage": false
  }
}
```

---

### GET /users/:id

Get a user by their ID.

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
    "username": "jane_doe",
    "display_name": "Jane Doe",
    "avatar_url": null,
    "bio": "Software engineer",
    "status": "online",
    "last_seen": "2026-03-13T10:00:00.000Z"
  }
}
```

**Errors:**

| Status | Code | Cause |
|---|---|---|
| `400` | `BAD_REQUEST` | Invalid MongoDB ObjectId |
| `404` | `NOT_FOUND` | User does not exist |

---

### POST /users/:id/block

Block a user. Blocked users cannot send you messages or view your profile.

**Response `200`:**

```json
{
  "success": true,
  "message": "User blocked"
}
```

---

### DELETE /users/:id/block

Unblock a previously blocked user.

**Response `200`:**

```json
{
  "success": true,
  "message": "User unblocked"
}
```

---

## 3. Conversations

> All endpoints require authentication.

### GET /conversations?page=1&limit=30

List the current user's conversations, sorted by most recent message.

**Query Parameters:**

| Param | Type | Default | Max |
|---|---|---|---|
| `page` | integer | 1 | — |
| `limit` | integer | 30 | 100 |

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "docs": [
      {
        "_id": "65f2b3c4d5e6f7a8b9c0d1e2",
        "type": "private",
        "participants": [
          {
            "user": {
              "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
              "username": "jane_doe",
              "display_name": "Jane Doe",
              "avatar_url": null,
              "status": "online"
            },
            "role": "member",
            "unread_count": 0
          },
          {
            "user": {
              "_id": "65f1b2c3d4e5f6a7b8c9d0e1",
              "username": "john_dev",
              "display_name": "John",
              "avatar_url": null,
              "status": "offline"
            },
            "role": "member",
            "unread_count": 3
          }
        ],
        "last_message": {
          "content": "Hey, are you there?",
          "sender": "65f1b2c3d4e5f6a7b8c9d0e1",
          "type": "text",
          "timestamp": "2026-03-13T09:45:00.000Z"
        },
        "updatedAt": "2026-03-13T09:45:00.000Z"
      }
    ],
    "total": 12,
    "page": 1,
    "limit": 30,
    "totalPages": 1,
    "hasNextPage": false,
    "hasPrevPage": false
  }
}
```

---

### POST /conversations/private

Get an existing private conversation with a user, or create one if it doesn't exist.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `user_id` | string (ObjectId) | Yes |

**Example Request:**

```http
POST /api/v1/conversations/private
Authorization: Bearer <token>
Content-Type: application/json

{
  "user_id": "65f1b2c3d4e5f6a7b8c9d0e1"
}
```

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "_id": "65f2b3c4d5e6f7a8b9c0d1e2",
    "type": "private",
    "participants": [ ... ],
    "createdAt": "2026-03-13T10:00:00.000Z"
  }
}
```

---

### GET /conversations/:id

Get a single conversation by ID.

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "_id": "65f2b3c4d5e6f7a8b9c0d1e2",
    "type": "group",
    "participants": [ ... ],
    "group_info": {
      "name": "Dev Team",
      "description": "Development team chat",
      "avatar_url": null,
      "settings": { ... }
    },
    "pinned_messages": [],
    "last_message": { ... }
  }
}
```

---

### PUT /conversations/:id/mute

Mute a conversation for the current user.

**Request Body:**

| Field | Type | Required | Description |
|---|---|---|---|
| `duration` | number | No | Mute duration in milliseconds. Omit for indefinite mute. |

**Response `200`:**

```json
{
  "success": true,
  "message": "Conversation muted"
}
```

---

## 4. Messages

> All endpoints require authentication.

### GET /conversations/:id/messages

Get messages for a conversation with cursor-based pagination (by `sequence_number`).

**Query Parameters:**

| Param | Type | Description |
|---|---|---|
| `limit` | integer | Messages to return (default: 50, max: 100) |
| `before` | integer | Get messages before this sequence number (scroll up) |
| `after` | integer | Get messages after this sequence number (scroll down) |
| `types` | string | Comma-separated message types filter (e.g., `image,video`) |

**Example:** `GET /api/v1/conversations/65f2.../messages?limit=30&before=150`

**Response `200`:**

```json
{
  "success": true,
  "data": [
    {
      "_id": "65f3c4d5e6f7a8b9c0d1e2f3",
      "conversation": "65f2b3c4d5e6f7a8b9c0d1e2",
      "sender": {
        "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
        "username": "jane_doe",
        "display_name": "Jane Doe",
        "avatar_url": null
      },
      "type": "text",
      "content": "Hello everyone!",
      "sequence_number": 142,
      "client_message_id": "client-uuid-abc-123",
      "delivery_status": [
        { "user": "65f1b2c3d4e5f6a7b8c9d0e1", "status": "read", "timestamp": "2026-03-13T10:02:00.000Z" }
      ],
      "reactions": [
        { "user": "65f1b2c3d4e5f6a7b8c9d0e1", "emoji": "👍", "timestamp": "2026-03-13T10:03:00.000Z" }
      ],
      "reply_to": null,
      "forwarded_from": null,
      "mentions": [],
      "is_edited": false,
      "deleted_for_everyone": false,
      "createdAt": "2026-03-13T10:00:00.000Z"
    }
  ]
}
```

---

### POST /conversations/:id/messages

Send a message to a conversation.

**Rate Limit:** 60 messages / minute

**Request Body:**

| Field | Type | Required | Description |
|---|---|---|---|
| `content` | string | Yes (for text) | Message text (max 10,000 chars) |
| `message_type` | string | No | `text` (default), `image`, `video`, `audio`, `file`, `location`, `emoji`, `gif` |
| `media` | string (ObjectId) | No | Media ID (from upload) |
| `reply_to` | string (ObjectId) | No | Message ID being replied to |
| `forwarded_from` | string (ObjectId) | No | Original message ID if forwarding |
| `mentions` | string[] | No | Array of user IDs mentioned |
| `client_message_id` | string | No | Client-generated UUID for deduplication |
| `location` | object | No | `{ lat, lng }` for location messages |

**Example Request:**

```http
POST /api/v1/conversations/65f2.../messages
Authorization: Bearer <token>
Content-Type: application/json

{
  "content": "Hello, how are you?",
  "message_type": "text",
  "client_message_id": "550e8400-e29b-41d4-a716-446655440000"
}
```

**Response `201`:**

```json
{
  "success": true,
  "message": "Message sent",
  "data": {
    "_id": "65f3c4d5e6f7a8b9c0d1e2f3",
    "conversation": "65f2b3c4d5e6f7a8b9c0d1e2",
    "sender": "65f1a2b3c4d5e6f7a8b9c0d1",
    "type": "text",
    "content": "Hello, how are you?",
    "sequence_number": 143,
    "client_message_id": "550e8400-e29b-41d4-a716-446655440000",
    "delivery_status": [],
    "reactions": [],
    "createdAt": "2026-03-13T10:05:00.000Z"
  }
}
```

**Errors:**

| Status | Code | Cause |
|---|---|---|
| `400` | `BAD_REQUEST` | Empty content, invalid conversation |
| `403` | `FORBIDDEN` | Not a participant of the conversation |
| `429` | `MESSAGE_RATE_LIMITED` | Message rate limit exceeded |

---

### PUT /conversations/:id/messages/:messageId

Edit a message. Only the sender can edit. Only text content can be changed.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `content` | string | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Message edited",
  "data": {
    "_id": "65f3c4d5e6f7a8b9c0d1e2f3",
    "content": "Hello, how are you doing?",
    "is_edited": true,
    "edited_at": "2026-03-13T10:06:00.000Z"
  }
}
```

---

### DELETE /conversations/:id/messages/:messageId

Delete a message.

**Request Body:**

| Field | Type | Required | Description |
|---|---|---|---|
| `for_everyone` | boolean | No | `true` to delete for all participants, `false` (default) to delete for self only |

**Response `200`:**

```json
{
  "success": true,
  "message": "Message deleted"
}
```

---

### POST /conversations/:id/messages/read

Mark all messages in a conversation as read up to a specific message.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `message_id` | string (ObjectId) | No (marks all if omitted) |

**Response `200`:**

```json
{
  "success": true,
  "message": "Messages marked as read"
}
```

---

### POST /conversations/:id/messages/:messageId/reactions

Add a reaction to a message.

**Request Body:**

| Field | Type | Required | Description |
|---|---|---|---|
| `emoji` | string | Yes | Emoji character (e.g., `👍`, `❤️`, `😂`) |

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "_id": "65f3c4d5e6f7a8b9c0d1e2f3",
    "reactions": [
      { "user": "65f1a2b3c4d5e6f7a8b9c0d1", "emoji": "👍", "timestamp": "2026-03-13T10:07:00.000Z" }
    ]
  }
}
```

---

### DELETE /conversations/:id/messages/:messageId/reactions

Remove the current user's reaction from a message.

**Response `200`:**

```json
{
  "success": true,
  "data": { ... }
}
```

---

### POST /conversations/:id/pin

Pin a message in a conversation.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `message_id` | string (ObjectId) | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Message pinned"
}
```

---

### DELETE /conversations/:id/pin

Unpin a message.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `message_id` | string (ObjectId) | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Message unpinned"
}
```

---

### GET /conversations/:id/media?type=image&page=1&limit=20

Get media messages in a conversation, optionally filtered by type.

**Query Parameters:**

| Param | Type | Default |
|---|---|---|
| `type` | string | all (image, video, audio, file) |
| `page` | integer | 1 |
| `limit` | integer | 20 |

**Response `200`:**

```json
{
  "success": true,
  "data": [ ... ]
}
```

---

## 5. Groups

> All endpoints require authentication.

### POST /groups

Create a new group conversation.

**Request Body:**

| Field | Type | Required | Validation |
|---|---|---|---|
| `group_name` | string | Yes | 1–100 chars |
| `description` | string | No | Max 500 chars |
| `profile_picture` | string | No | URL |
| `is_public` | boolean | No | Default: false |
| `member_ids` | string[] | No | Array of user ObjectIds to add |

**Example Request:**

```http
POST /api/v1/groups
Authorization: Bearer <token>
Content-Type: application/json

{
  "group_name": "Project Alpha",
  "description": "Discussion for Project Alpha",
  "member_ids": [
    "65f1b2c3d4e5f6a7b8c9d0e1",
    "65f1c3d4e5f6a7b8c9d0e1f2"
  ]
}
```

**Response `201`:**

```json
{
  "success": true,
  "message": "Group created",
  "data": {
    "_id": "65f4d5e6f7a8b9c0d1e2f3a4",
    "type": "group",
    "participants": [
      { "user": "65f1a2b3c4d5e6f7a8b9c0d1", "role": "owner" },
      { "user": "65f1b2c3d4e5f6a7b8c9d0e1", "role": "member" },
      { "user": "65f1c3d4e5f6a7b8c9d0e1f2", "role": "member" }
    ],
    "group_info": {
      "name": "Project Alpha",
      "description": "Discussion for Project Alpha"
    }
  }
}
```

---

### GET /groups/my

Get all groups the current user belongs to.

**Response `200`:**

```json
{
  "success": true,
  "data": [ ... ]
}
```

---

### GET /groups/:id

Get group details.

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "_id": "65f4d5e6f7a8b9c0d1e2f3a4",
    "type": "group",
    "group_info": {
      "name": "Project Alpha",
      "description": "Discussion for Project Alpha",
      "avatar_url": null
    },
    "participants": [ ... ]
  }
}
```

---

### PUT /groups/:id

Update group info. Requires **admin** or **owner** role.

**Request Body** (all optional):

| Field | Type |
|---|---|
| `group_name` | string |
| `description` | string |
| `profile_picture` | string |
| `is_public` | boolean |

**Response `200`:**

```json
{
  "success": true,
  "message": "Group updated",
  "data": { ... }
}
```

---

### GET /groups/:id/members

Get all members of a group.

**Response `200`:**

```json
{
  "success": true,
  "data": [
    {
      "user": {
        "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
        "username": "jane_doe",
        "display_name": "Jane Doe",
        "avatar_url": null,
        "status": "online"
      },
      "role": "owner",
      "joined_at": "2026-03-10T08:00:00.000Z"
    }
  ]
}
```

---

### POST /groups/:id/members

Add members to a group. Requires **admin** or **owner** role. Max 500 members per group.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `user_ids` | string[] | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Members added",
  "data": { ... }
}
```

---

### DELETE /groups/:id/members/:userId

Remove a member from a group. Requires **admin** or **owner** role.

**Response `200`:**

```json
{
  "success": true,
  "message": "Member removed",
  "data": { ... }
}
```

---

### POST /groups/:id/leave

Leave a group. If the owner leaves, ownership is transferred to the first admin (or first member).

**Response `200`:**

```json
{
  "success": true,
  "message": "Left group"
}
```

---

### POST /groups/:id/admins/promote

Promote a member to admin. Requires **owner** role.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `user_id` | string (ObjectId) | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Member promoted to admin"
}
```

---

### POST /groups/:id/admins/demote

Demote an admin to member. Requires **owner** role.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `user_id` | string (ObjectId) | Yes |

**Response `200`:**

```json
{
  "success": true,
  "message": "Admin demoted to member"
}
```

---

## 6. Media

> All endpoints require authentication.

Media files are uploaded directly to AWS S3 using presigned URLs. The flow is:

```
1. Frontend → POST /media/upload-url → gets S3 presigned URL + media ID
2. Frontend → PUT <presigned-url> with file body → uploads to S3 directly
3. Frontend → PUT /media/:id/confirm → tells backend upload is complete
4. Frontend → attaches media ID to a message
```

### POST /media/upload-url

Get a presigned URL for uploading a file to S3.

**Rate Limit:** 50 requests / hour

**Request Body:**

| Field | Type | Required | Description |
|---|---|---|---|
| `file_name` | string | Yes | Original file name |
| `mime_type` | string | Yes | MIME type (e.g., `image/jpeg`, `video/mp4`) |
| `file_size` | number | Yes | File size in bytes |
| `conversation_id` | string | Yes | Target conversation ID |

**Example Request:**

```http
POST /api/v1/media/upload-url
Authorization: Bearer <token>
Content-Type: application/json

{
  "file_name": "photo.jpg",
  "mime_type": "image/jpeg",
  "file_size": 2048000,
  "conversation_id": "65f2b3c4d5e6f7a8b9c0d1e2"
}
```

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "media_id": "65f5e6f7a8b9c0d1e2f3a4b5",
    "upload_url": "https://dakpion-media.s3.amazonaws.com/...",
    "s3_key": "uploads/65f1.../1710300000-photo.jpg",
    "expires_in": 3600
  }
}
```

---

### POST /media/chunk-upload

Initiate a chunked upload for large files.

**Rate Limit:** 50 requests / hour

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `file_name` | string | Yes |
| `mime_type` | string | Yes |
| `total_size` | number | Yes |
| `chunk_size` | number | Yes |
| `conversation_id` | string | Yes |

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "media_id": "65f5e6f7a8b9c0d1e2f3a4b5",
    "upload_id": "s3-multipart-upload-id",
    "chunk_urls": [ ... ]
  }
}
```

---

### PUT /media/:id/confirm

Confirm that the file has been uploaded to S3.

**Response `200`:**

```json
{
  "success": true,
  "message": "Upload confirmed",
  "data": {
    "_id": "65f5e6f7a8b9c0d1e2f3a4b5",
    "file_name": "photo.jpg",
    "mime_type": "image/jpeg",
    "size": 2048000,
    "s3_key": "uploads/65f1.../1710300000-photo.jpg",
    "thumbnail": {
      "s3_key": "thumbnails/65f1.../1710300000-photo.jpg",
      "width": 200,
      "height": 200
    },
    "status": "uploaded"
  }
}
```

---

### GET /media/download?key={s3_key}

Get a presigned download URL for a file.

**Query Parameters:**

| Param | Type | Required |
|---|---|---|
| `key` | string | Yes |

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "url": "https://dakpion-media.s3.amazonaws.com/..."
  }
}
```

---

### DELETE /media/:id

Delete a media file.

**Response `200`:**

```json
{
  "success": true,
  "message": "Media deleted"
}
```

---

### GET /media/conversation/:conversationId?type=image&page=1&limit=20

Get all media files in a conversation.

**Query Parameters:**

| Param | Type | Default |
|---|---|---|
| `type` | string | all |
| `page` | integer | 1 |
| `limit` | integer | 20 |

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "docs": [ ... ],
    "total": 45,
    "page": 1,
    "limit": 20,
    "totalPages": 3
  }
}
```

---

## 7. Notifications

> All endpoints require authentication.

### GET /notifications?page=1&limit=30

Get the current user's notifications.

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "docs": [
      {
        "_id": "65f6f7a8b9c0d1e2f3a4b5c6",
        "recipient": "65f1a2b3c4d5e6f7a8b9c0d1",
        "type": "new_message",
        "title": "New Message",
        "body": "Jane: Hello, how are you?",
        "data": {
          "conversation_id": "65f2b3c4d5e6f7a8b9c0d1e2"
        },
        "is_read": false,
        "createdAt": "2026-03-13T10:05:00.000Z"
      }
    ],
    "total": 25,
    "page": 1,
    "limit": 30
  }
}
```

---

### GET /notifications/unread-count

Get the count of unread notifications.

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "count": 5
  }
}
```

---

### PUT /notifications/:id/read

Mark a single notification as read.

**Response `200`:**

```json
{
  "success": true,
  "message": "Notification marked as read"
}
```

---

### PUT /notifications/read-all

Mark all notifications as read.

**Response `200`:**

```json
{
  "success": true,
  "message": "All notifications marked as read"
}
```

---

## 8. Search

> All endpoints require authentication. Powered by Elasticsearch.

### GET /search?q={query}&type={type}

Search across messages, users, or groups.

**Query Parameters:**

| Param | Type | Required | Description |
|---|---|---|---|
| `q` | string | Yes | Search query (1–200 chars) |
| `type` | string | No | Filter: `messages`, `users`, or `groups`. Default: messages across your conversations |
| `from` | integer | No | Offset for pagination (default: 0) |
| `size` | integer | No | Results per page (default: 20, max: 100) |

**Example — Search users:**

```http
GET /api/v1/search?q=jane&type=users&size=5
Authorization: Bearer <token>
```

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "hits": [
      {
        "_id": "65f1a2b3c4d5e6f7a8b9c0d1",
        "username": "jane_doe",
        "display_name": "Jane Doe",
        "_score": 5.2
      }
    ],
    "total": 1
  }
}
```

**Example — Search messages:**

```http
GET /api/v1/search?q=meeting+tomorrow&type=messages
Authorization: Bearer <token>
```

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "hits": [
      {
        "_id": "65f3c4d5e6f7a8b9c0d1e2f3",
        "content": "Let's have a meeting tomorrow at 10am",
        "conversation": "65f2b3c4d5e6f7a8b9c0d1e2",
        "sender": "65f1a2b3c4d5e6f7a8b9c0d1",
        "highlight": {
          "content": ["Let's have a <em>meeting</em> <em>tomorrow</em> at 10am"]
        }
      }
    ],
    "total": 3
  }
}
```

---

### GET /search/conversations/:conversationId?q={query}

Search messages within a specific conversation.

**Query Parameters:**

| Param | Type | Required |
|---|---|---|
| `q` | string | Yes |
| `from` | integer | No |
| `size` | integer | No |

**Response `200`:** Same format as message search above.

---

## 9. Admin & Moderation

### POST /admin/reports

🔒 **Requires Authentication** (any user)

Submit a report against a user or message.

**Request Body:**

| Field | Type | Required | Validation |
|---|---|---|---|
| `reason` | string | Yes | `spam`, `harassment`, `hate_speech`, `violence`, `nudity`, `misinformation`, `other` |
| `description` | string | No | Details (max 1000 chars) |
| `reported_user_id` | string | No | User being reported |
| `reported_message_id` | string | No | Message being reported |

**Response `201`:**

```json
{
  "success": true,
  "message": "Report submitted",
  "data": {
    "_id": "65f7a8b9c0d1e2f3a4b5c6d7",
    "reporter": "65f1a2b3c4d5e6f7a8b9c0d1",
    "reason": "spam",
    "status": "pending"
  }
}
```

---

> The following endpoints require **admin** role.

### GET /admin/reports?page=1&limit=30

Get pending reports.

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "docs": [ ... ],
    "total": 5,
    "page": 1,
    "limit": 30
  }
}
```

---

### PUT /admin/reports/:id

Review a report and take action.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `resolution` | string | Yes |
| `action` | string | No |

**Response `200`:**

```json
{
  "success": true,
  "message": "Report reviewed"
}
```

---

### GET /admin/users?page=1&limit=20

List all users (admin view).

---

### POST /admin/users/:id/ban

Ban a user.

**Request Body:**

| Field | Type | Required |
|---|---|---|
| `reason` | string | No |

**Response `200`:**

```json
{
  "success": true,
  "message": "User banned"
}
```

---

### POST /admin/users/:id/unban

Unban a user.

**Response `200`:**

```json
{
  "success": true,
  "message": "User unbanned"
}
```

---

### GET /admin/analytics/dashboard

Get analytics dashboard data.

**Response `200`:**

```json
{
  "success": true,
  "data": {
    "dau": 1250,
    "total_messages_today": 45000,
    "total_users": 15000,
    "total_conversations": 8500,
    "trends": { ... }
  }
}
```

---

### GET /admin/analytics/messages?days=30

Get message statistics over time.

**Response `200`:**

```json
{
  "success": true,
  "data": [ ... ]
}
```

---

### GET /admin/analytics/hourly

Get hourly message statistics for the current day.

**Response `200`:**

```json
{
  "success": true,
  "data": [ ... ]
}
```

---

## 10. Health & Metrics

These endpoints do **not** require authentication.

### GET /health

Returns service health status and dependency checks.

**Response `200` (healthy) / `503` (degraded):**

```json
{
  "status": "ok",
  "timestamp": "2026-03-13T10:00:00.000Z",
  "uptime": 3600.5,
  "service": "dakpion-chat-backend",
  "version": "1.0.0",
  "checks": {
    "mongodb": "healthy",
    "redis": "healthy"
  }
}
```

---

### GET /ready

Kubernetes readiness probe. Returns `200` when DB is connected.

**Response `200`:**

```json
{ "status": "ready" }
```

**Response `503`:**

```json
{ "status": "not ready" }
```

---

### GET /metrics

Prometheus-formatted metrics for monitoring.

**Response `200`:** Plain text Prometheus exposition format.
