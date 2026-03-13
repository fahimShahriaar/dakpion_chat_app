'use strict';

require('dotenv').config();

const config = {
    env: process.env.NODE_ENV || 'development',
    port: parseInt(process.env.PORT, 10) || 3000,
    apiVersion: process.env.API_VERSION || 'v1',

    mongodb: {
        uri: process.env.MONGODB_URI || 'mongodb://localhost:27017/dakpion_chat',
        options: {
            maxPoolSize: parseInt(process.env.MONGODB_POOL_SIZE, 10) || 50,
            maxIdleTimeMS: parseInt(process.env.MONGODB_MAX_IDLE_TIME, 10) || 30000,
            serverSelectionTimeoutMS: 5000,
            socketTimeoutMS: 45000,
            retryWrites: true,
            w: 'majority',
        },
    },

    redis: {
        host: process.env.REDIS_HOST || 'localhost',
        port: parseInt(process.env.REDIS_PORT, 10) || 6379,
        password: process.env.REDIS_PASSWORD || undefined,
        db: parseInt(process.env.REDIS_DB, 10) || 0,
        keyPrefix: process.env.REDIS_KEY_PREFIX || 'dakpion:',
        retryDelayMs: 1000,
        maxRetries: 10,
    },

    kafka: {
        brokers: (process.env.KAFKA_BROKERS || 'localhost:9092').split(','),
        clientId: process.env.KAFKA_CLIENT_ID || 'dakpion-backend',
        groupId: process.env.KAFKA_GROUP_ID || 'dakpion-consumer-group',
        topics: {
            messages: 'chat.messages',
            notifications: 'chat.notifications',
            presence: 'chat.presence',
            analytics: 'chat.analytics',
            media: 'chat.media',
            moderation: 'chat.moderation',
            deadLetter: 'chat.dead-letter',
        },
    },

    jwt: {
        secret: process.env.JWT_SECRET,
        expiresIn: process.env.JWT_EXPIRES_IN || '15m',
        refreshSecret: process.env.JWT_REFRESH_SECRET,
        refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN || '7d',
        issuer: 'dakpion-chat',
        audience: 'dakpion-users',
    },

    aws: {
        region: process.env.AWS_REGION || 'us-east-1',
        accessKeyId: process.env.AWS_ACCESS_KEY_ID,
        secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY,
        s3: {
            bucketName: process.env.S3_BUCKET_NAME || 'dakpion-media',
            presignedUrlExpiry: parseInt(process.env.S3_PRESIGNED_URL_EXPIRY, 10) || 3600,
        },
    },

    elasticsearch: {
        node: process.env.ELASTICSEARCH_NODE || 'http://localhost:9200',
        auth: {
            username: process.env.ELASTICSEARCH_USERNAME || undefined,
            password: process.env.ELASTICSEARCH_PASSWORD || undefined,
        },
    },

    firebase: {
        projectId: process.env.FIREBASE_PROJECT_ID,
        credentialsPath: process.env.FIREBASE_CREDENTIALS_PATH,
    },

    rateLimit: {
        windowMs: parseInt(process.env.RATE_LIMIT_WINDOW_MS, 10) || 900000,
        max: parseInt(process.env.RATE_LIMIT_MAX_REQUESTS, 10) || 100,
    },

    cors: {
        origin: process.env.CORS_ORIGIN || 'http://localhost:3001',
        credentials: true,
        methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
        allowedHeaders: ['Content-Type', 'Authorization', 'X-Request-ID'],
    },

    logging: {
        level: process.env.LOG_LEVEL || 'debug',
        format: process.env.LOG_FORMAT || 'combined',
    },

    app: {
        maxGroupMembers: parseInt(process.env.MAX_GROUP_MEMBERS, 10) || 500,
        maxFileSize: parseInt(process.env.MAX_FILE_SIZE, 10) || 104857600, // 100MB
        maxMessageLength: parseInt(process.env.MAX_MESSAGE_LENGTH, 10) || 10000,
        messageRetentionDays: parseInt(process.env.MESSAGE_RETENTION_DAYS, 10) || 365,
    },

    monitoring: {
        prometheus: {
            port: parseInt(process.env.PROMETHEUS_PORT, 10) || 9090,
        },
        jaeger: {
            agentHost: process.env.JAEGER_AGENT_HOST || 'localhost',
            agentPort: parseInt(process.env.JAEGER_AGENT_PORT, 10) || 6832,
        },
    },
};

// Validate critical config in production
if (config.env === 'production') {
    const required = ['jwt.secret', 'jwt.refreshSecret'];
    for (const key of required) {
        const value = key.split('.').reduce((obj, k) => obj && obj[k], config);
        if (!value) {
            throw new Error(`Missing required config: ${key}`);
        }
    }
}

module.exports = config;
