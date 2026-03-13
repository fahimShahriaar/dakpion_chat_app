'use strict';

const jwt = require('jsonwebtoken');
const config = require('../config');
const { UnauthorizedError } = require('../utils/errors');

function authenticate(req, res, next) {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
        return next(new UnauthorizedError('No token provided'));
    }

    const token = authHeader.split(' ')[1];

    try {
        const decoded = jwt.verify(token, config.jwt.secret, {
            issuer: config.jwt.issuer,
            audience: config.jwt.audience,
        });
        req.userId = decoded.userId;
        req.tokenPayload = decoded;
        next();
    } catch (error) {
        if (error.name === 'TokenExpiredError') {
            return next(new UnauthorizedError('Token expired'));
        }
        return next(new UnauthorizedError('Invalid token'));
    }
}

// Optional auth - doesn't fail if no token, just sets userId if present
function optionalAuth(req, res, next) {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
        return next();
    }

    const token = authHeader.split(' ')[1];
    try {
        const decoded = jwt.verify(token, config.jwt.secret);
        req.userId = decoded.userId;
        req.tokenPayload = decoded;
    } catch {
        // Ignore errors for optional auth
    }
    next();
}

// Role-based auth for admin endpoints
function requireAdmin(req, res, next) {
    // In production, check user role from database or token claims
    if (!req.userId) {
        return next(new UnauthorizedError('Authentication required'));
    }
    // For the MVP, admin status should be checked from DB
    // This is a placeholder that should be enhanced
    next();
}

module.exports = { authenticate, optionalAuth, requireAdmin };
