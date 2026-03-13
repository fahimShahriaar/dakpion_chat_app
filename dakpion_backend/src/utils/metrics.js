'use strict';

const promClient = require('prom-client');
const logger = require('../utils/logger');

// Create a Registry
const register = new promClient.Registry();

// Add default metrics
promClient.collectDefaultMetrics({ register });

// Custom metrics
const httpRequestDuration = new promClient.Histogram({
    name: 'http_request_duration_seconds',
    help: 'Duration of HTTP requests in seconds',
    labelNames: ['method', 'route', 'status_code'],
    buckets: [0.001, 0.005, 0.015, 0.05, 0.1, 0.2, 0.5, 1, 2, 5],
    registers: [register],
});

const httpRequestsTotal = new promClient.Counter({
    name: 'http_requests_total',
    help: 'Total number of HTTP requests',
    labelNames: ['method', 'route', 'status_code'],
    registers: [register],
});

const websocketConnectionsGauge = new promClient.Gauge({
    name: 'websocket_connections_active',
    help: 'Number of active WebSocket connections',
    registers: [register],
});

const messagesProcessedTotal = new promClient.Counter({
    name: 'messages_processed_total',
    help: 'Total number of messages processed',
    labelNames: ['type'],
    registers: [register],
});

const kafkaMessagesTotal = new promClient.Counter({
    name: 'kafka_messages_total',
    help: 'Total number of Kafka messages',
    labelNames: ['topic', 'action'],
    registers: [register],
});

// Middleware to track HTTP metrics
function metricsMiddleware(req, res, next) {
    const end = httpRequestDuration.startTimer();

    res.on('finish', () => {
        const route = req.route ? req.route.path : req.path;
        const labels = {
            method: req.method,
            route,
            status_code: res.statusCode,
        };
        end(labels);
        httpRequestsTotal.inc(labels);
    });

    next();
}

// Metrics endpoint handler
async function metricsHandler(req, res) {
    try {
        res.set('Content-Type', register.contentType);
        res.end(await register.metrics());
    } catch (error) {
        logger.error('Metrics error:', error.message);
        res.status(500).end();
    }
}

module.exports = {
    register,
    metricsMiddleware,
    metricsHandler,
    websocketConnectionsGauge,
    messagesProcessedTotal,
    kafkaMessagesTotal,
    httpRequestDuration,
    httpRequestsTotal,
};
