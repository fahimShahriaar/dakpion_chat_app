'use strict';

const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const compression = require('compression');
const morgan = require('morgan');
const mongoSanitize = require('express-mongo-sanitize');
const hpp = require('hpp');
const cookieParser = require('cookie-parser');

const config = require('./config');
const routes = require('./routes');
const { errorHandler, notFoundHandler } = require('./middlewares/errorHandler');
const { apiLimiter } = require('./middlewares/rateLimiter');
const { metricsMiddleware, metricsHandler } = require('./utils/metrics');
const logger = require('./utils/logger');
const database = require('./config/database');

class App {
    constructor() {
        this.app = express();
        this._setupMiddleware();
        this._setupRoutes();
        this._setupErrorHandling();
    }

    _setupMiddleware() {
        // Security headers
        this.app.set('trust proxy', 1);
        this.app.use(helmet({
            contentSecurityPolicy: config.env === 'production' ? undefined : false,
        }));

        // CORS
        this.app.use(cors(config.cors));

        // Body parsing
        this.app.use(express.json({ limit: '10mb' }));
        this.app.use(express.urlencoded({ extended: true, limit: '10mb' }));
        this.app.use(cookieParser());

        // Data sanitization against NoSQL injection
        this.app.use(mongoSanitize());

        // Prevent HTTP parameter pollution
        this.app.use(hpp());

        // Compression
        this.app.use(compression());

        // Logging
        if (config.env !== 'test') {
            this.app.use(morgan('combined', {
                stream: { write: (message) => logger.info(message.trim()) },
            }));
        }

        // Prometheus metrics
        this.app.use(metricsMiddleware);

        // Rate limiting
        this.app.use(`/api/${config.apiVersion}`, apiLimiter);

        // Request ID
        this.app.use((req, res, next) => {
            req.requestId = req.headers['x-request-id'] || require('uuid').v4();
            res.setHeader('X-Request-ID', req.requestId);
            next();
        });
    }

    _setupRoutes() {
        // Health check
        this.app.get('/health', async (req, res) => {
            const health = {
                status: 'ok',
                timestamp: new Date().toISOString(),
                uptime: process.uptime(),
                service: 'dakpion-chat-backend',
                version: require('../package.json').version,
                checks: {},
            };

            // MongoDB health
            health.checks.mongodb = database.isHealthy() ? 'healthy' : 'unhealthy';

            // Redis health
            try {
                const redis = require('./config/redis');
                health.checks.redis = redis.isHealthy() ? 'healthy' : 'unhealthy';
            } catch {
                health.checks.redis = 'unhealthy';
            }

            const isHealthy = Object.values(health.checks).every((v) => v === 'healthy');
            health.status = isHealthy ? 'ok' : 'degraded';

            res.status(isHealthy ? 200 : 503).json(health);
        });

        // Readiness check
        this.app.get('/ready', (req, res) => {
            if (database.isHealthy()) {
                res.status(200).json({ status: 'ready' });
            } else {
                res.status(503).json({ status: 'not ready' });
            }
        });

        // Metrics endpoint
        this.app.get('/metrics', metricsHandler);

        // API routes
        this.app.use(`/api/${config.apiVersion}`, routes);
    }

    _setupErrorHandling() {
        // 404 handler
        this.app.use(notFoundHandler);

        // Global error handler
        this.app.use(errorHandler);
    }

    getApp() {
        return this.app;
    }
}

module.exports = new App().getApp();
