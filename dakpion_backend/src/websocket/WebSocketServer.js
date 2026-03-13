'use strict';

const { Server } = require('socket.io');
const { createAdapter } = require('@socket.io/redis-adapter');
const jwt = require('jsonwebtoken');
const config = require('../config');
const redisConfig = require('../config/redis');
const logger = require('../utils/logger');
const SocketHandlers = require('./SocketHandlers');

class WebSocketServer {
    constructor() {
        this.io = null;
        this.handlers = null;
    }

    async initialize(httpServer) {
        this.io = new Server(httpServer, {
            cors: {
                origin: config.cors.origin,
                methods: config.cors.methods,
                credentials: true,
            },
            pingTimeout: 60000,
            pingInterval: 25000,
            maxHttpBufferSize: 1e7, // 10MB
            transports: ['websocket', 'polling'],
            allowUpgrades: true,
            perMessageDeflate: {
                threshold: 1024, // compress messages above 1KB
            },
            connectionStateRecovery: {
                maxDisconnectionDuration: 2 * 60 * 1000, // 2 minutes
                skipMiddlewares: true,
            },
        });

        // Setup Redis adapter for horizontal scaling
        try {
            const pubClient = redisConfig.getPublisher();
            const subClient = redisConfig.getSubscriber();
            if (pubClient && subClient) {
                this.io.adapter(createAdapter(pubClient, subClient));
                logger.info('Socket.IO Redis adapter configured');
            }
        } catch (error) {
            logger.warn('Socket.IO Redis adapter not configured:', error.message);
        }

        // Authentication middleware
        this.io.use(async (socket, next) => {
            try {
                const token = socket.handshake.auth.token || socket.handshake.query.token;
                if (!token) {
                    return next(new Error('Authentication required'));
                }

                const decoded = jwt.verify(token, config.jwt.secret);
                socket.userId = decoded.userId;
                socket.deviceId = socket.handshake.query.deviceId || 'default';
                next();
            } catch (error) {
                next(new Error('Invalid token'));
            }
        });

        // Initialize handlers
        this.handlers = new SocketHandlers(this.io);

        // Connection handler
        this.io.on('connection', (socket) => {
            this.handlers.handleConnection(socket);
        });

        logger.info('WebSocket server initialized');
        return this.io;
    }

    getIO() {
        return this.io;
    }

    // Emit to specific user (across all their connections/servers)
    async emitToUser(userId, event, data) {
        if (!this.io) return;
        this.io.to(`user:${userId}`).emit(event, data);
    }

    // Emit to all participants of a conversation
    async emitToConversation(conversationId, event, data, excludeUserId) {
        if (!this.io) return;
        const room = `conv:${conversationId}`;
        if (excludeUserId) {
            this.io.to(room).except(`user:${excludeUserId}`).emit(event, data);
        } else {
            this.io.to(room).emit(event, data);
        }
    }

    // Get connected user count
    async getConnectedCount() {
        if (!this.io) return 0;
        const sockets = await this.io.fetchSockets();
        return sockets.length;
    }
}

module.exports = new WebSocketServer();
