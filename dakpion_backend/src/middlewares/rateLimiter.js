'use strict';

const rateLimit = require('express-rate-limit');
const config = require('../config');
const logger = require('../utils/logger');

// General API rate limiter
const apiLimiter = rateLimit({
    windowMs: config.rateLimit.windowMs,
    max: config.rateLimit.max,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
        success: false,
        message: 'Too many requests, please try again later',
        errorCode: 'RATE_LIMITED',
    },
    keyGenerator: (req) => req.userId || req.ip,
    handler: (req, res, next, options) => {
        logger.warn(`Rate limit exceeded: ${req.ip} ${req.path}`);
        res.status(options.statusCode).json(options.message);
    },
});

// Strict limiter for auth endpoints
const authLimiter = rateLimit({
    windowMs: 15 * 60 * 1000, // 15 minutes
    max: 10,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
        success: false,
        message: 'Too many authentication attempts, please try again later',
        errorCode: 'AUTH_RATE_LIMITED',
    },
    keyGenerator: (req) => req.ip,
});

// Message sending limiter
const messageLimiter = rateLimit({
    windowMs: 60 * 1000, // 1 minute
    max: 60, // 60 messages per minute
    standardHeaders: true,
    legacyHeaders: false,
    message: {
        success: false,
        message: 'Message rate limit exceeded',
        errorCode: 'MESSAGE_RATE_LIMITED',
    },
    keyGenerator: (req) => req.userId || req.ip,
});

// Upload limiter
const uploadLimiter = rateLimit({
    windowMs: 60 * 60 * 1000, // 1 hour
    max: 50,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
        success: false,
        message: 'Upload rate limit exceeded',
        errorCode: 'UPLOAD_RATE_LIMITED',
    },
    keyGenerator: (req) => req.userId || req.ip,
});

module.exports = {
    apiLimiter,
    authLimiter,
    messageLimiter,
    uploadLimiter,
};
