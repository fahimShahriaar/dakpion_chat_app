'use strict';

const http = require('http');
const app = require('./app');
const config = require('./config');
const database = require('./config/database');
const redisClient = require('./config/redis');
const kafkaClient = require('./config/kafka');
const elasticsearchClient = require('./config/elasticsearch');
const webSocketServer = require('./websocket/WebSocketServer');
const notificationService = require('./services/NotificationService');
const messageConsumer = require('./queues/consumers/MessageConsumer');
const logger = require('./utils/logger');

const server = http.createServer(app);

async function startServer() {
    try {
        // Connect to MongoDB
        logger.info('Connecting to MongoDB...');
        await database.connect();

        // Connect to Redis
        logger.info('Connecting to Redis...');
        try {
            await redisClient.connect();
        } catch (error) {
            logger.warn('Redis connection failed (non-fatal):', error.message);
        }

        // Connect to Kafka
        logger.info('Connecting to Kafka...');
        try {
            await kafkaClient.connect();
            await messageConsumer.start();
        } catch (error) {
            logger.warn('Kafka connection failed (non-fatal):', error.message);
        }

        // Connect to Elasticsearch
        logger.info('Connecting to Elasticsearch...');
        try {
            await elasticsearchClient.connect();
        } catch (error) {
            logger.warn('Elasticsearch connection failed (non-fatal):', error.message);
        }

        // Initialize Firebase
        await notificationService.initialize();

        // Initialize WebSocket server
        await webSocketServer.initialize(server);

        // Start HTTP server
        server.listen(config.port, () => {
            logger.info(`
╔══════════════════════════════════════════════════╗
║     Dakpion Chat Backend Server Started          ║
║──────────────────────────────────────────────────║
║  Environment:  ${config.env.padEnd(33)}║
║  Port:         ${String(config.port).padEnd(33)}║
║  API Version:  ${config.apiVersion.padEnd(33)}║
║  Process PID:  ${String(process.pid).padEnd(33)}║
╚══════════════════════════════════════════════════╝
      `);
        });

        // Graceful shutdown
        const shutdown = async (signal) => {
            logger.info(`${signal} received. Starting graceful shutdown...`);

            server.close(async () => {
                logger.info('HTTP server closed');

                try {
                    await database.disconnect();
                    await redisClient.disconnect();
                    await kafkaClient.disconnect();
                    logger.info('All connections closed. Exiting.');
                    process.exit(0);
                } catch (error) {
                    logger.error('Error during shutdown:', error);
                    process.exit(1);
                }
            });

            // Force exit after 30 seconds
            setTimeout(() => {
                logger.error('Forced shutdown after timeout');
                process.exit(1);
            }, 30000);
        };

        process.on('SIGTERM', () => shutdown('SIGTERM'));
        process.on('SIGINT', () => shutdown('SIGINT'));

        process.on('unhandledRejection', (reason) => {
            logger.error('Unhandled Rejection:', reason);
        });

        process.on('uncaughtException', (error) => {
            logger.error('Uncaught Exception:', error);
            shutdown('uncaughtException');
        });
    } catch (error) {
        logger.error('Failed to start server:', error);
        process.exit(1);
    }
}

startServer();

module.exports = server;
