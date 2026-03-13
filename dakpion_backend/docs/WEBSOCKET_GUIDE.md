# Dakpion Chat Backend — WebSocket Guide

> Real-time communication reference for frontend developers.

---

## Table of Contents

1. [Connecting](#1-connecting)
2. [Authentication](#2-authentication)
3. [Connection Lifecycle](#3-connection-lifecycle)
4. [Client → Server Events](#4-client--server-events)
5. [Server → Client Events](#5-server--client-events)
6. [Message Format](#6-message-format)
7. [Presence System](#7-presence-system)
8. [Typing Indicators](#8-typing-indicators)
9. [Error Handling](#9-error-handling)
10. [Reconnection](#10-reconnection)
11. [Code Examples](#11-code-examples)

---

## 1. Connecting

Dakpion uses **Socket.IO** (not raw WebSocket). Use the Socket.IO client library for your platform.

### Connection URL

```
ws://localhost:3000       # Development
wss://api.dakpion.com     # Production
```

### Install Client Library

```bash
# JavaScript / TypeScript
npm install socket.io-client

# React Native
npm install socket.io-client

# Flutter (Dart)
# Use socket_io_client package

# Swift (iOS)
# Use Socket.IO-Client-Swift
```

### Supported Transports

| Transport | Priority |
|---|---|
| `websocket` | Primary (preferred) |
| `polling` | Fallback (HTTP long-polling) |

The client automatically upgrades from polling to WebSocket when available.

---

## 2. Authentication

Authentication is done during the Socket.IO handshake. Pass your JWT access token in the `auth` object.

```js
import { io } from 'socket.io-client';

const socket = io('http://localhost:3000', {
  auth: {
    token: 'eyJhbGciOiJIUzI1NiIs...'  // JWT access token
  },
  query: {
    deviceId: 'my-device-id'  // Optional: unique device identifier
  },
  transports: ['websocket', 'polling'],
  autoConnect: true
});
```

### Authentication Errors

If the token is invalid or expired, the connection is rejected:

```js
socket.on('connect_error', (error) => {
  if (error.message === 'Authentication required' || error.message === 'Invalid token') {
    // Refresh your access token and reconnect
    const newToken = await refreshAccessToken();
    socket.auth.token = newToken;
    socket.connect();
  }
});
```

---

## 3. Connection Lifecycle

```
┌────────────┐
│  connect() │
└─────┬──────┘
      │
      ▼
┌─────────────────┐     Failed      ┌───────────────────┐
│  Authenticating  │ ───────────►   │  connect_error     │
│  (JWT verify)    │                 │  (retry or re-auth)│
└─────┬───────────┘                 └───────────────────┘
      │ Success
      ▼
┌─────────────────┐
│  Connected       │
│  ► Joins rooms   │
│  ► Sets online   │
│  ► Gets pending  │
│    messages       │
└─────┬───────────┘
      │
      │  (connection lost)
      ▼
┌─────────────────┐
│  Disconnected    │
│  ► Auto-retry    │
│  ► Sets offline  │
└─────────────────┘
```

### On Connection

When a client connects successfully, the server automatically:

1. Joins the user's **personal room** (`user:{userId}`) for direct events.
2. Joins all **conversation rooms** (`conv:{conversationId}`) the user belongs to.
3. Sets the user's presence to **online** and broadcasts it to contacts.
4. Delivers any **pending messages** that were sent while the user was offline.

### Connection Events

```js
socket.on('connect', () => {
  console.log('Connected:', socket.id);
});

socket.on('disconnect', (reason) => {
  console.log('Disconnected:', reason);
  // reason: 'io server disconnect', 'io client disconnect',
  //         'ping timeout', 'transport close', 'transport error'
});

socket.on('connect_error', (error) => {
  console.error('Connection error:', error.message);
});
```

---

## 4. Client → Server Events

Events that the frontend emits to the server.

---

### `message:send`

Send a message to a conversation.

**Payload:**

```js
socket.emit('message:send', {
  conversation_id: '65f2b3c4d5e6f7a8b9c0d1e2',
  content: 'Hello, everyone!',
  message_type: 'text',                          // 'text' | 'image' | 'video' | 'audio' | 'file' | 'location' | 'emoji' | 'gif'
  client_message_id: '550e8400-e29b-41d4-a716-446655440000',  // Client-generated UUID for dedup
  reply_to: null,                                 // Optional: message ID being replied to
  forwarded_from: null,                           // Optional: original message ID
  mentions: [],                                   // Optional: array of user IDs
  media: null,                                    // Optional: media ID from upload
  location: null                                  // Optional: { lat: 40.7128, lng: -74.0060 }
}, (response) => {
  // Acknowledgment callback
  if (response.success) {
    console.log('Sent:', response.message);
    // response.message contains the full message object with _id, sequence_number, etc.
  } else {
    console.error('Failed:', response.error);
  }
});
```

**Acknowledgment Response:**

```json
{
  "success": true,
  "message": {
    "_id": "65f3c4d5e6f7a8b9c0d1e2f3",
    "conversation": "65f2b3c4d5e6f7a8b9c0d1e2",
    "sender": "65f1a2b3c4d5e6f7a8b9c0d1",
    "type": "text",
    "content": "Hello, everyone!",
    "sequence_number": 143,
    "client_message_id": "550e8400-e29b-41d4-a716-446655440000",
    "createdAt": "2026-03-13T10:05:00.000Z"
  }
}
```

---

### `message:delivered`

Acknowledge that messages have been delivered to the client device.

```js
socket.emit('message:delivered', {
  conversation_id: '65f2b3c4d5e6f7a8b9c0d1e2',
  message_ids: [
    '65f3c4d5e6f7a8b9c0d1e2f3',
    '65f3c4d5e6f7a8b9c0d1e2f4'
  ]
});
```

No acknowledgment callback.

---

### `message:read`

Mark messages in a conversation as read.

```js
socket.emit('message:read', {
  conversation_id: '65f2b3c4d5e6f7a8b9c0d1e2',
  message_id: '65f3c4d5e6f7a8b9c0d1e2f3'  // Read up to this message
});
```

---

### `message:edit`

Edit a previously sent message.

```js
socket.emit('message:edit', {
  message_id: '65f3c4d5e6f7a8b9c0d1e2f3',
  conversation_id: '65f2b3c4d5e6f7a8b9c0d1e2',
  content: 'Hello, everyone! (edited)'
}, (response) => {
  if (response.success) {
    console.log('Edited:', response.message);
  }
});
```

---

### `message:delete`

Delete a message.

```js
socket.emit('message:delete', {
  message_id: '65f3c4d5e6f7a8b9c0d1e2f3',
  conversation_id: '65f2b3c4d5e6f7a8b9c0d1e2',
  for_everyone: true   // false = delete for self only
}, (response) => {
  if (response.success) {
    console.log('Deleted');
  }
});
```

---

### `message:react`

Add a reaction to a message.

```js
socket.emit('message:react', {
  message_id: '65f3c4d5e6f7a8b9c0d1e2f3',
  conversation_id: '65f2b3c4d5e6f7a8b9c0d1e2',
  emoji: '👍'
}, (response) => {
  if (response.success) {
    console.log('Reacted');
  }
});
```

---

### `typing:start`

Notify other participants that the user is typing.

```js
socket.emit('typing:start', {
  conversation_id: '65f2b3c4d5e6f7a8b9c0d1e2'
});
```

> The server automatically clears typing status after 10 seconds.

---

### `typing:stop`

Notify that the user stopped typing.

```js
socket.emit('typing:stop', {
  conversation_id: '65f2b3c4d5e6f7a8b9c0d1e2'
});
```

---

### `presence:get`

Request the presence status of one or more users.

```js
// Single user
socket.emit('presence:get', {
  user_id: '65f1b2c3d4e5f6a7b8c9d0e1'
}, (response) => {
  console.log(response.presence);
  // { status: 'online', last_seen: '2026-03-13T10:00:00.000Z' }
});

// Multiple users (bulk)
socket.emit('presence:get', {
  user_ids: [
    '65f1b2c3d4e5f6a7b8c9d0e1',
    '65f1c3d4e5f6a7b8c9d0e1f2'
  ]
}, (response) => {
  console.log(response.presence);
  // { '65f1b2...': { status: 'online' }, '65f1c3...': { status: 'offline', last_seen: '...' } }
});
```

---

### `presence:away`

Set the user's status to away.

```js
socket.emit('presence:away');
```

---

### `conversation:join`

Join a conversation room to receive its events (e.g., after being added to a new group).

```js
socket.emit('conversation:join', {
  conversation_id: '65f4d5e6f7a8b9c0d1e2f3a4'
});
```

---

### `conversation:leave`

Leave a conversation room (stop receiving events for it).

```js
socket.emit('conversation:leave', {
  conversation_id: '65f4d5e6f7a8b9c0d1e2f3a4'
});
```

---

### `heartbeat`

Send periodic heartbeats to keep presence alive. Recommended interval: every 30 seconds.

```js
setInterval(() => {
  socket.emit('heartbeat');
}, 30000);
```

> If no heartbeat is received for 5 minutes, the user is set to offline.

---

## 5. Server → Client Events

Events that the server emits to clients.

---

### `message:new`

A new message was sent in a conversation you belong to (by another user).

```js
socket.on('message:new', (data) => {
  console.log('New message in', data.conversation_id);
  console.log('Message:', data.message);
  
  // data.message structure:
  // {
  //   _id: '65f3c4d5e6f7a8b9c0d1e2f3',
  //   conversation: '65f2b3c4d5e6f7a8b9c0d1e2',
  //   sender: '65f1b2c3d4e5f6a7b8c9d0e1',
  //   type: 'text',
  //   content: 'Hey there!',
  //   sequence_number: 144,
  //   client_message_id: 'uuid...',
  //   reply_to: null,
  //   mentions: [],
  //   createdAt: '2026-03-13T10:10:00.000Z'
  // }

  // Acknowledge delivery
  socket.emit('message:delivered', {
    conversation_id: data.conversation_id,
    message_ids: [data.message._id]
  });
});
```

---

### `message:status`

Message delivery/read status update.

```js
socket.on('message:status', (data) => {
  console.log(`Messages ${data.status} by user ${data.user_id}`);
  
  // data structure:
  // {
  //   conversation_id: '65f2b3...',
  //   message_ids: ['65f3c4...'],     // for 'delivered' status
  //   message_id: '65f3c4...',        // for 'read' status
  //   status: 'delivered' | 'read',
  //   user_id: '65f1b2...'
  // }
});
```

---

### `message:edited`

A message was edited.

```js
socket.on('message:edited', (data) => {
  console.log('Edited message:', data.message._id);
  
  // data structure:
  // {
  //   conversation_id: '65f2b3...',
  //   message: {
  //     _id: '65f3c4...',
  //     content: 'Updated content',
  //     is_edited: true,
  //     edited_at: '2026-03-13T10:12:00.000Z'
  //   }
  // }
});
```

---

### `message:deleted`

A message was deleted for everyone.

```js
socket.on('message:deleted', (data) => {
  console.log('Deleted message:', data.message_id);
  
  // data structure:
  // {
  //   conversation_id: '65f2b3...',
  //   message_id: '65f3c4...',
  //   for_everyone: true
  // }
});
```

---

### `message:reaction`

A user reacted to a message.

```js
socket.on('message:reaction', (data) => {
  console.log(`${data.user_id} reacted with ${data.emoji}`);
  
  // data structure:
  // {
  //   conversation_id: '65f2b3...',
  //   message_id: '65f3c4...',
  //   user_id: '65f1b2...',
  //   emoji: '👍'
  // }
});
```

---

### `typing:update`

A user started or stopped typing.

```js
socket.on('typing:update', (data) => {
  if (data.is_typing) {
    showTypingIndicator(data.conversation_id, data.user_id);
  } else {
    hideTypingIndicator(data.conversation_id, data.user_id);
  }
  
  // data structure:
  // {
  //   conversation_id: '65f2b3...',
  //   user_id: '65f1b2...',
  //   is_typing: true | false
  // }
});
```

---

### `presence:update`

A user's presence status changed.

```js
socket.on('presence:update', (data) => {
  updateUserStatus(data.user_id, data.status);
  
  // data structure:
  // {
  //   user_id: '65f1b2...',
  //   status: 'online' | 'offline' | 'away',
  //   last_seen: '2026-03-13T10:15:00.000Z'
  // }
});
```

---

### `presence:status`

Response to a `presence:get` request (via acknowledgment callback).

---

### `messages:pending`

Delivered on connection — messages that were sent while the user was offline.

```js
socket.on('messages:pending', (data) => {
  console.log(`${data.messages.length} pending messages`);
  
  // Process and display each message
  for (const message of data.messages) {
    displayMessage(message);
  }
  
  // Acknowledge delivery for all
  const byConversation = {};
  for (const msg of data.messages) {
    const convId = msg.conversation.toString();
    if (!byConversation[convId]) byConversation[convId] = [];
    byConversation[convId].push(msg._id);
  }
  
  for (const [convId, msgIds] of Object.entries(byConversation)) {
    socket.emit('message:delivered', {
      conversation_id: convId,
      message_ids: msgIds
    });
  }
});
```

---

### `error`

Server-side error.

```js
socket.on('error', (data) => {
  console.error('Server error:', data.message);
});
```

---

## 6. Message Format

### Standard Message Object

All messages follow this structure (in both REST API responses and WebSocket events):

```json
{
  "_id": "65f3c4d5e6f7a8b9c0d1e2f3",
  "conversation": "65f2b3c4d5e6f7a8b9c0d1e2",
  "sender": "65f1a2b3c4d5e6f7a8b9c0d1",
  "type": "text",
  "content": "Hello, everyone!",
  "sequence_number": 143,
  "client_message_id": "550e8400-e29b-41d4-a716-446655440000",
  "delivery_status": [
    {
      "user": "65f1b2c3d4e5f6a7b8c9d0e1",
      "status": "delivered",
      "timestamp": "2026-03-13T10:05:30.000Z"
    }
  ],
  "reactions": [
    {
      "user": "65f1b2c3d4e5f6a7b8c9d0e1",
      "emoji": "👍",
      "timestamp": "2026-03-13T10:06:00.000Z"
    }
  ],
  "reply_to": null,
  "forwarded_from": null,
  "mentions": [],
  "media": null,
  "is_edited": false,
  "edited_at": null,
  "deleted_for_everyone": false,
  "createdAt": "2026-03-13T10:05:00.000Z",
  "updatedAt": "2026-03-13T10:05:00.000Z"
}
```

### Message Types

| Type | `content` | `media` | Additional Fields |
|---|---|---|---|
| `text` | Message text | — | — |
| `image` | Optional caption | Media ID | — |
| `video` | Optional caption | Media ID | — |
| `audio` | — | Media ID | — |
| `file` | — | Media ID | — |
| `location` | Display text | — | `location: { lat, lng }` |
| `emoji` | Emoji character | — | — |
| `gif` | — | Media ID or URL | — |

### Delivery Status Flow

```
sent → delivered → read
```

| Status | Meaning |
|---|---|
| `sent` | Server received and stored the message |
| `delivered` | Recipient's device received the message |
| `read` | Recipient opened/viewed the message |

### Client Message ID (Deduplication)

Always include a `client_message_id` (UUID v4) with messages sent via WebSocket. If the connection drops and the client retries, the server uses this ID to prevent duplicate messages.

```js
import { v4 as uuidv4 } from 'uuid';

const clientMessageId = uuidv4();
socket.emit('message:send', {
  conversation_id: '...',
  content: 'Hello',
  client_message_id: clientMessageId
});
```

---

## 7. Presence System

### Status Values

| Status | Meaning | TTL |
|---|---|---|
| `online` | User has an active connection | 5 minutes (refreshed by heartbeat) |
| `offline` | No active connection | 24 hours (then removed) |
| `away` | User manually set away or idle | Same as online |

### How It Works

1. **On connect** → Status set to `online`, broadcasted to all conversation participants.
2. **Heartbeat every 30s** → Refreshes the 5-minute online TTL.
3. **On disconnect** → Status set to `offline` with `last_seen` timestamp.
4. **Manual away** → Client emits `presence:away`.

### Querying Presence

Use the `presence:get` event to check user statuses (see [Client Events](#presenceget)).

### Subscribing to Updates

`presence:update` events are automatically emitted to all conversation rooms when a user's status changes. You don't need to subscribe explicitly — just listen on the socket.

---

## 8. Typing Indicators

### Implementation Pattern

```js
let typingTimeout;

function onInputChange(conversationId) {
  // Start typing
  socket.emit('typing:start', { conversation_id: conversationId });
  
  // Reset the stop timer
  clearTimeout(typingTimeout);
  typingTimeout = setTimeout(() => {
    socket.emit('typing:stop', { conversation_id: conversationId });
  }, 3000);  // Stop after 3 seconds of inactivity
}

// Listen for others typing
socket.on('typing:update', (data) => {
  if (data.is_typing) {
    showTypingBubble(data.conversation_id, data.user_id);
  } else {
    hideTypingBubble(data.conversation_id, data.user_id);
  }
});
```

> **Note:** The server auto-clears typing status after 10 seconds, so even if a `typing:stop` event is lost, the indicator will eventually disappear.

---

## 9. Error Handling

### Connection Errors

```js
socket.on('connect_error', (error) => {
  console.error('Connection failed:', error.message);
  // 'Authentication required' — no token provided
  // 'Invalid token' — token expired or malformed
});
```

### Event Errors (via Callback)

```js
socket.emit('message:send', payload, (response) => {
  if (!response.success) {
    console.error('Send failed:', response.error);
    // Retry or show error to user
  }
});
```

### Server-Side Errors

```js
socket.on('error', (data) => {
  console.error('Server error:', data.message);
});
```

---

## 10. Reconnection

Socket.IO has built-in reconnection with exponential backoff.

### Default Behavior

- Reconnects automatically on disconnect.
- Uses exponential backoff (1s, 2s, 4s, ... up to 30s).
- No limit on reconnection attempts.

### Custom Configuration

```js
const socket = io('http://localhost:3000', {
  auth: { token: accessToken },
  reconnection: true,
  reconnectionAttempts: Infinity,
  reconnectionDelay: 1000,
  reconnectionDelayMax: 30000,
  randomizationFactor: 0.5
});
```

### Connection State Recovery

The server supports **connection state recovery** for disconnections under 2 minutes. If the client reconnects within 2 minutes, it will:

- Rejoin all rooms automatically.
- Receive any events missed during disconnection.

### Token Refresh on Reconnect

```js
socket.on('connect_error', async (error) => {
  if (error.message === 'Invalid token') {
    try {
      const newToken = await refreshAccessToken();
      socket.auth.token = newToken;
      socket.connect();
    } catch (e) {
      // Redirect to login
      redirectToLogin();
    }
  }
});
```

---

## 11. Code Examples

### Complete React Integration

```jsx
import { useEffect, useRef, useState } from 'react';
import { io } from 'socket.io-client';

export function useSocket(accessToken) {
  const socketRef = useRef(null);
  const [isConnected, setIsConnected] = useState(false);

  useEffect(() => {
    if (!accessToken) return;

    const socket = io('http://localhost:3000', {
      auth: { token: accessToken },
      transports: ['websocket', 'polling'],
    });

    socket.on('connect', () => {
      setIsConnected(true);
      console.log('Socket connected');
    });

    socket.on('disconnect', () => {
      setIsConnected(false);
    });

    socket.on('connect_error', (error) => {
      console.error('Socket error:', error.message);
    });

    socketRef.current = socket;

    // Heartbeat
    const heartbeat = setInterval(() => {
      if (socket.connected) socket.emit('heartbeat');
    }, 30000);

    return () => {
      clearInterval(heartbeat);
      socket.disconnect();
    };
  }, [accessToken]);

  return { socket: socketRef.current, isConnected };
}
```

### Complete React Native Integration

```jsx
import { useEffect, useRef } from 'react';
import { AppState } from 'react-native';
import { io } from 'socket.io-client';

export function useChatSocket(token) {
  const socketRef = useRef(null);

  useEffect(() => {
    const socket = io('http://localhost:3000', {
      auth: { token },
      transports: ['websocket'],  // WebSocket only for mobile
      forceNew: true
    });

    socketRef.current = socket;

    // Handle app state changes
    const subscription = AppState.addEventListener('change', (state) => {
      if (state === 'active' && !socket.connected) {
        socket.connect();
      } else if (state === 'background') {
        socket.emit('presence:away');
      }
    });

    return () => {
      subscription.remove();
      socket.disconnect();
    };
  }, [token]);

  return socketRef;
}
```

### Sending a Message (Full Flow)

```js
import { v4 as uuidv4 } from 'uuid';

function sendMessage(socket, conversationId, content) {
  return new Promise((resolve, reject) => {
    const clientMessageId = uuidv4();

    socket.emit('message:send', {
      conversation_id: conversationId,
      content,
      message_type: 'text',
      client_message_id: clientMessageId
    }, (response) => {
      if (response.success) {
        resolve(response.message);
      } else {
        reject(new Error(response.error));
      }
    });

    // Timeout if no ack received
    setTimeout(() => reject(new Error('Send timeout')), 10000);
  });
}
```

### Listening to All Conversation Events

```js
function setupConversationListeners(socket, handlers) {
  socket.on('message:new', handlers.onNewMessage);
  socket.on('message:status', handlers.onStatusUpdate);
  socket.on('message:edited', handlers.onMessageEdited);
  socket.on('message:deleted', handlers.onMessageDeleted);
  socket.on('message:reaction', handlers.onReaction);
  socket.on('typing:update', handlers.onTypingUpdate);
  socket.on('presence:update', handlers.onPresenceUpdate);
  socket.on('messages:pending', handlers.onPendingMessages);

  return () => {
    socket.off('message:new', handlers.onNewMessage);
    socket.off('message:status', handlers.onStatusUpdate);
    socket.off('message:edited', handlers.onMessageEdited);
    socket.off('message:deleted', handlers.onMessageDeleted);
    socket.off('message:reaction', handlers.onReaction);
    socket.off('typing:update', handlers.onTypingUpdate);
    socket.off('presence:update', handlers.onPresenceUpdate);
    socket.off('messages:pending', handlers.onPendingMessages);
  };
}
```

---

## Quick Reference — Events Summary

### Client → Server

| Event | Data | Ack | Description |
|---|---|---|---|
| `message:send` | `{ conversation_id, content, message_type, client_message_id, ... }` | Yes | Send message |
| `message:delivered` | `{ conversation_id, message_ids }` | No | Confirm delivery |
| `message:read` | `{ conversation_id, message_id }` | No | Mark as read |
| `message:edit` | `{ message_id, conversation_id, content }` | Yes | Edit message |
| `message:delete` | `{ message_id, conversation_id, for_everyone }` | Yes | Delete message |
| `message:react` | `{ message_id, conversation_id, emoji }` | Yes | Add reaction |
| `typing:start` | `{ conversation_id }` | No | Start typing |
| `typing:stop` | `{ conversation_id }` | No | Stop typing |
| `presence:get` | `{ user_id }` or `{ user_ids }` | Yes | Get presence |
| `presence:away` | — | No | Set away |
| `conversation:join` | `{ conversation_id }` | No | Join room |
| `conversation:leave` | `{ conversation_id }` | No | Leave room |
| `heartbeat` | — | No | Keep alive |

### Server → Client

| Event | Data | Description |
|---|---|---|
| `message:new` | `{ message, conversation_id }` | New message from another user |
| `message:status` | `{ conversation_id, status, user_id, message_id(s) }` | Delivery/read receipt |
| `message:edited` | `{ conversation_id, message }` | Message was edited |
| `message:deleted` | `{ conversation_id, message_id, for_everyone }` | Message was deleted |
| `message:reaction` | `{ conversation_id, message_id, user_id, emoji }` | Reaction added |
| `typing:update` | `{ conversation_id, user_id, is_typing }` | Typing indicator |
| `presence:update` | `{ user_id, status, last_seen }` | Presence change |
| `messages:pending` | `{ messages: [...] }` | Offline messages on login |
| `error` | `{ message }` | Server error |
