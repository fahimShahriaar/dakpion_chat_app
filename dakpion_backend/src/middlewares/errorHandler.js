'use strict';

const { AppError } = require('../utils/errors');
const logger = require('../utils/logger');
const config = require('../config');

function errorHandler(err, req, res, _next) {
    // Log error
    if (err.isOperational) {
        logger.warn('Operational error:', {
            message: err.message,
            statusCode: err.statusCode,
            errorCode: err.errorCode,
            path: req.path,
            method: req.method,
        });
    } else {
        logger.error('Unexpected error:', {
            message: err.message,
            stack: err.stack,
            path: req.path,
            method: req.method,
        });
    }

    // Mongoose validation error
    if (err.name === 'ValidationError') {
        const messages = Object.values(err.errors).map((e) => e.message);
        return res.status(400).json({
            success: false,
            message: 'Validation error',
            errors: messages,
            errorCode: 'VALIDATION_ERROR',
        });
    }

    // Mongoose duplicate key error
    if (err.code === 11000) {
        const field = Object.keys(err.keyValue)[0];
        return res.status(409).json({
            success: false,
            message: `Duplicate value for ${field}`,
            errorCode: 'DUPLICATE_KEY',
        });
    }

    // Mongoose cast error (invalid ObjectId)
    if (err.name === 'CastError') {
        return res.status(400).json({
            success: false,
            message: 'Invalid ID format',
            errorCode: 'INVALID_ID',
        });
    }

    // JWT errors
    if (err.name === 'JsonWebTokenError') {
        return res.status(401).json({
            success: false,
            message: 'Invalid token',
            errorCode: 'INVALID_TOKEN',
        });
    }

    if (err.name === 'TokenExpiredError') {
        return res.status(401).json({
            success: false,
            message: 'Token expired',
            errorCode: 'TOKEN_EXPIRED',
        });
    }

    // Operational errors (AppError instances)
    if (err instanceof AppError) {
        return res.status(err.statusCode).json({
            success: false,
            message: err.message,
            errorCode: err.errorCode,
        });
    }

    // Unknown errors - don't leak details in production
    const statusCode = err.statusCode || 500;
    const message = config.env === 'production'
        ? 'An unexpected error occurred'
        : err.message;

    return res.status(statusCode).json({
        success: false,
        message,
        errorCode: 'INTERNAL_ERROR',
        ...(config.env !== 'production' && { stack: err.stack }),
    });
}

// 404 handler
function notFoundHandler(req, res) {
    res.status(404).json({
        success: false,
        message: `Route ${req.method} ${req.path} not found`,
        errorCode: 'ROUTE_NOT_FOUND',
    });
}

module.exports = { errorHandler, notFoundHandler };
