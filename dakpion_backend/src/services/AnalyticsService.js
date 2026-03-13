'use strict';

const redisClient = require('../config/redis');
const logger = require('../utils/logger');

class AnalyticsService {
    _getClient() {
        return redisClient.getClient();
    }

    // Track message counts using Redis HyperLogLog and counters
    async trackMessage(conversationId, senderId) {
        const client = this._getClient();
        if (!client) return;

        const today = new Date().toISOString().split('T')[0];
        const pipeline = client.pipeline();

        // Daily message count
        pipeline.incr(`analytics:messages:daily:${today}`);
        pipeline.expire(`analytics:messages:daily:${today}`, 90 * 86400); // 90 days

        // Per-conversation daily count
        pipeline.incr(`analytics:messages:conv:${conversationId}:${today}`);
        pipeline.expire(`analytics:messages:conv:${conversationId}:${today}`, 30 * 86400);

        // Daily active users
        pipeline.pfadd(`analytics:dau:${today}`, senderId.toString());
        pipeline.expire(`analytics:dau:${today}`, 90 * 86400);

        // Hourly stats
        const hour = new Date().toISOString().substring(0, 13);
        pipeline.incr(`analytics:messages:hourly:${hour}`);
        pipeline.expire(`analytics:messages:hourly:${hour}`, 7 * 86400);

        await pipeline.exec();
    }

    async trackUserConnection(userId) {
        const client = this._getClient();
        if (!client) return;

        const today = new Date().toISOString().split('T')[0];
        await client.pfadd(`analytics:dau:${today}`, userId.toString());
    }

    async trackMediaUpload(mediaType) {
        const client = this._getClient();
        if (!client) return;

        const today = new Date().toISOString().split('T')[0];
        await client.incr(`analytics:media:${mediaType}:${today}`);
    }

    // Get dashboard stats
    async getDashboardStats() {
        const client = this._getClient();
        if (!client) return {};

        const today = new Date().toISOString().split('T')[0];
        const yesterday = new Date(Date.now() - 86400000).toISOString().split('T')[0];

        const pipeline = client.pipeline();
        pipeline.get(`analytics:messages:daily:${today}`);
        pipeline.get(`analytics:messages:daily:${yesterday}`);
        pipeline.pfcount(`analytics:dau:${today}`);
        pipeline.pfcount(`analytics:dau:${yesterday}`);

        const results = await pipeline.exec();

        return {
            today: {
                messages: parseInt(results[0][1] || '0', 10),
                active_users: parseInt(results[2][1] || '0', 10),
            },
            yesterday: {
                messages: parseInt(results[1][1] || '0', 10),
                active_users: parseInt(results[3][1] || '0', 10),
            },
        };
    }

    // Get message stats for last N days
    async getMessageStats(days = 30) {
        const client = this._getClient();
        if (!client) return [];

        const stats = [];
        const pipeline = client.pipeline();

        for (let i = 0; i < days; i++) {
            const date = new Date(Date.now() - i * 86400000).toISOString().split('T')[0];
            pipeline.get(`analytics:messages:daily:${date}`);
            pipeline.pfcount(`analytics:dau:${date}`);
        }

        const results = await pipeline.exec();

        for (let i = 0; i < days; i++) {
            const date = new Date(Date.now() - i * 86400000).toISOString().split('T')[0];
            stats.push({
                date,
                messages: parseInt(results[i * 2][1] || '0', 10),
                active_users: parseInt(results[i * 2 + 1][1] || '0', 10),
            });
        }

        return stats.reverse();
    }

    // Get hourly stats for today
    async getHourlyStats() {
        const client = this._getClient();
        if (!client) return [];

        const today = new Date().toISOString().split('T')[0];
        const stats = [];
        const pipeline = client.pipeline();

        for (let h = 0; h < 24; h++) {
            const hour = `${today}T${String(h).padStart(2, '0')}`;
            pipeline.get(`analytics:messages:hourly:${hour}`);
        }

        const results = await pipeline.exec();

        for (let h = 0; h < 24; h++) {
            stats.push({
                hour: h,
                messages: parseInt(results[h][1] || '0', 10),
            });
        }

        return stats;
    }
}

module.exports = new AnalyticsService();
