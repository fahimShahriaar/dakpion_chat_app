'use strict';

const redisClient = require('../config/redis');
const logger = require('../utils/logger');

const PRESENCE_KEY_PREFIX = 'presence:';
const TYPING_KEY_PREFIX = 'typing:';
const PRESENCE_TTL = 300; // 5 minutes
const TYPING_TTL = 10; // 10 seconds

class PresenceService {
    _getClient() {
        return redisClient.getClient();
    }

    async setOnline(userId) {
        const client = this._getClient();
        if (!client) return;
        const key = `${PRESENCE_KEY_PREFIX}${userId}`;
        await client.hset(key, {
            status: 'online',
            last_seen: new Date().toISOString(),
        });
        await client.expire(key, PRESENCE_TTL);
    }

    async setOffline(userId) {
        const client = this._getClient();
        if (!client) return;
        const key = `${PRESENCE_KEY_PREFIX}${userId}`;
        await client.hset(key, {
            status: 'offline',
            last_seen: new Date().toISOString(),
        });
        await client.expire(key, 86400); // Keep offline status for 24 hours
    }

    async setAway(userId) {
        const client = this._getClient();
        if (!client) return;
        const key = `${PRESENCE_KEY_PREFIX}${userId}`;
        await client.hset(key, {
            status: 'away',
            last_seen: new Date().toISOString(),
        });
        await client.expire(key, PRESENCE_TTL);
    }

    async getPresence(userId) {
        const client = this._getClient();
        if (!client) return { status: 'offline', last_seen: null };
        const key = `${PRESENCE_KEY_PREFIX}${userId}`;
        const data = await client.hgetall(key);
        if (!data || !data.status) {
            return { status: 'offline', last_seen: null };
        }
        return data;
    }

    async getBulkPresence(userIds) {
        const client = this._getClient();
        if (!client) return {};

        const pipeline = client.pipeline();
        userIds.forEach((id) => {
            pipeline.hgetall(`${PRESENCE_KEY_PREFIX}${id}`);
        });

        const results = await pipeline.exec();
        const presenceMap = {};
        userIds.forEach((id, index) => {
            const [err, data] = results[index];
            if (!err && data && data.status) {
                presenceMap[id] = data;
            } else {
                presenceMap[id] = { status: 'offline', last_seen: null };
            }
        });

        return presenceMap;
    }

    async setTyping(userId, conversationId) {
        const client = this._getClient();
        if (!client) return;
        const key = `${TYPING_KEY_PREFIX}${conversationId}:${userId}`;
        await client.set(key, '1', 'EX', TYPING_TTL);
    }

    async clearTyping(userId, conversationId) {
        const client = this._getClient();
        if (!client) return;
        const key = `${TYPING_KEY_PREFIX}${conversationId}:${userId}`;
        await client.del(key);
    }

    async getTypingUsers(conversationId, userIds) {
        const client = this._getClient();
        if (!client) return [];

        const pipeline = client.pipeline();
        userIds.forEach((id) => {
            pipeline.get(`${TYPING_KEY_PREFIX}${conversationId}:${id}`);
        });

        const results = await pipeline.exec();
        const typingUsers = [];
        userIds.forEach((id, index) => {
            const [err, val] = results[index];
            if (!err && val) typingUsers.push(id);
        });

        return typingUsers;
    }

    // Track which server a user's WebSocket is connected to
    async setUserSocket(userId, serverId, socketId) {
        const client = this._getClient();
        if (!client) return;
        await client.hset(`socket:${userId}`, {
            server_id: serverId,
            socket_id: socketId,
            connected_at: new Date().toISOString(),
        });
        await client.expire(`socket:${userId}`, PRESENCE_TTL);
    }

    async getUserSocket(userId) {
        const client = this._getClient();
        if (!client) return null;
        return client.hgetall(`socket:${userId}`);
    }

    async removeUserSocket(userId) {
        const client = this._getClient();
        if (!client) return;
        await client.del(`socket:${userId}`);
    }

    // Heartbeat to keep presence alive
    async heartbeat(userId) {
        const client = this._getClient();
        if (!client) return;
        const key = `${PRESENCE_KEY_PREFIX}${userId}`;
        await client.expire(key, PRESENCE_TTL);
        const socketKey = `socket:${userId}`;
        await client.expire(socketKey, PRESENCE_TTL);
    }
}

module.exports = new PresenceService();
