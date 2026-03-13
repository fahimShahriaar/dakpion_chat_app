'use strict';

const { v4: uuidv4 } = require('uuid');
const crypto = require('crypto');

/**
 * Generate a unique ID using UUID v4
 */
function generateId() {
    return uuidv4();
}

/**
 * Generate a short numeric code for verification
 */
function generateVerificationCode(length = 6) {
    const max = Math.pow(10, length);
    const code = crypto.randomInt(0, max);
    return code.toString().padStart(length, '0');
}

/**
 * Paginate results with cursor-based pagination
 */
function buildPaginationMeta(total, page, limit) {
    const totalPages = Math.ceil(total / limit);
    return {
        total,
        page,
        limit,
        totalPages,
        hasNextPage: page < totalPages,
        hasPrevPage: page > 1,
    };
}

/**
 * Strip undefined values from an object
 */
function stripUndefined(obj) {
    return Object.fromEntries(Object.entries(obj).filter(([, v]) => v !== undefined));
}

/**
 * Sanitize user output (remove sensitive fields)
 */
function sanitizeUser(user) {
    if (!user) return null;
    const obj = typeof user.toObject === 'function' ? user.toObject() : { ...user };
    delete obj.password;
    delete obj.refreshTokens;
    delete obj.__v;
    return obj;
}

/**
 * Create a standardized API response
 */
function apiResponse(res, statusCode, data, message) {
    const response = {
        success: statusCode >= 200 && statusCode < 300,
        message,
    };
    if (data !== undefined) response.data = data;
    return res.status(statusCode).json(response);
}

/**
 * Async handler to wrap route handlers and catch errors
 */
function asyncHandler(fn) {
    return (req, res, next) => {
        Promise.resolve(fn(req, res, next)).catch(next);
    };
}

/**
 * Sleep utility for retry backoff
 */
function sleep(ms) {
    return new Promise((resolve) => setTimeout(resolve, ms));
}

/**
 * Retry a function with exponential backoff
 */
async function retryWithBackoff(fn, maxRetries = 3, baseDelayMs = 1000) {
    let lastError;
    for (let attempt = 0; attempt <= maxRetries; attempt++) {
        try {
            return await fn();
        } catch (error) {
            lastError = error;
            if (attempt < maxRetries) {
                const delay = baseDelayMs * Math.pow(2, attempt);
                await sleep(delay);
            }
        }
    }
    throw lastError;
}

module.exports = {
    generateId,
    generateVerificationCode,
    buildPaginationMeta,
    stripUndefined,
    sanitizeUser,
    apiResponse,
    asyncHandler,
    sleep,
    retryWithBackoff,
};
