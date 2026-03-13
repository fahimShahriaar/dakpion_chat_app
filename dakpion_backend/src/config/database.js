'use strict';

const mongoose = require('mongoose');
const config = require('./index');
const logger = require('../utils/logger');

class Database {
    constructor() {
        this.connection = null;
        this.isConnected = false;
    }

    async connect() {
        if (this.isConnected) {
            logger.info('MongoDB already connected');
            return this.connection;
        }

        try {
            mongoose.set('strictQuery', true);

            mongoose.connection.on('connected', () => {
                this.isConnected = true;
                logger.info('MongoDB connected successfully');
            });

            mongoose.connection.on('error', (err) => {
                logger.error('MongoDB connection error:', err);
                this.isConnected = false;
            });

            mongoose.connection.on('disconnected', () => {
                this.isConnected = false;
                logger.warn('MongoDB disconnected');
            });

            // Graceful shutdown
            process.on('SIGINT', async () => {
                await mongoose.connection.close();
                logger.info('MongoDB connection closed due to app termination');
                process.exit(0);
            });

            this.connection = await mongoose.connect(config.mongodb.uri, config.mongodb.options);
            return this.connection;
        } catch (error) {
            logger.error('Failed to connect to MongoDB:', error);
            throw error;
        }
    }

    async disconnect() {
        if (!this.isConnected) return;
        await mongoose.connection.close();
        this.isConnected = false;
        logger.info('MongoDB disconnected');
    }

    getConnection() {
        return mongoose.connection;
    }

    isHealthy() {
        return mongoose.connection.readyState === 1;
    }
}

module.exports = new Database();
