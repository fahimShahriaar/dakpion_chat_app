'use strict';

const Redis = require('ioredis');
const config = require('./index');
const logger = require('../utils/logger');

class RedisClient {
    constructor() {
        this.client = null;
        this.subscriber = null;
        this.publisher = null;
    }

    _createClient(name) {
        const client = new Redis({
            host: config.redis.host,
            port: config.redis.port,
            password: config.redis.password,
            db: config.redis.db,
            keyPrefix: config.redis.keyPrefix,
            retryStrategy: (times) => {
                if (times > config.redis.maxRetries) {
                    logger.error(`Redis ${name}: max retries reached`);
                    return null;
                }
                return Math.min(times * config.redis.retryDelayMs, 10000);
            },
            maxRetriesPerRequest: 3,
            enableReadyCheck: true,
            lazyConnect: true,
        });

        client.on('connect', () => logger.info(`Redis ${name}: connecting`));
        client.on('ready', () => logger.info(`Redis ${name}: ready`));
        client.on('error', (err) => logger.error(`Redis ${name} error:`, err.message));
        client.on('close', () => logger.warn(`Redis ${name}: connection closed`));
        client.on('reconnecting', () => logger.info(`Redis ${name}: reconnecting`));

        return client;
    }

    async connect() {
        this.client = this._createClient('main');
        this.subscriber = this._createClient('subscriber');
        this.publisher = this._createClient('publisher');

        await Promise.all([
            this.client.connect(),
            this.subscriber.connect(),
            this.publisher.connect(),
        ]);

        logger.info('All Redis connections established');
    }

    getClient() {
        return this.client;
    }

    getSubscriber() {
        return this.subscriber;
    }

    getPublisher() {
        return this.publisher;
    }

    async disconnect() {
        const clients = [this.client, this.subscriber, this.publisher].filter(Boolean);
        await Promise.all(clients.map((c) => c.quit()));
        logger.info('All Redis connections closed');
    }

    isHealthy() {
        return this.client && this.client.status === 'ready';
    }
}

module.exports = new RedisClient();
