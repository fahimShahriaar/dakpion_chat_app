'use strict';

class AppError extends Error {
    constructor(message, statusCode, errorCode) {
        super(message);
        this.statusCode = statusCode;
        this.errorCode = errorCode || 'UNKNOWN_ERROR';
        this.isOperational = true;
        Error.captureStackTrace(this, this.constructor);
    }
}

class BadRequestError extends AppError {
    constructor(message = 'Bad request', errorCode = 'BAD_REQUEST') {
        super(message, 400, errorCode);
    }
}

class UnauthorizedError extends AppError {
    constructor(message = 'Unauthorized', errorCode = 'UNAUTHORIZED') {
        super(message, 401, errorCode);
    }
}

class ForbiddenError extends AppError {
    constructor(message = 'Forbidden', errorCode = 'FORBIDDEN') {
        super(message, 403, errorCode);
    }
}

class NotFoundError extends AppError {
    constructor(message = 'Resource not found', errorCode = 'NOT_FOUND') {
        super(message, 404, errorCode);
    }
}

class ConflictError extends AppError {
    constructor(message = 'Resource conflict', errorCode = 'CONFLICT') {
        super(message, 409, errorCode);
    }
}

class TooManyRequestsError extends AppError {
    constructor(message = 'Too many requests', errorCode = 'RATE_LIMITED') {
        super(message, 429, errorCode);
    }
}

class InternalError extends AppError {
    constructor(message = 'Internal server error', errorCode = 'INTERNAL_ERROR') {
        super(message, 500, errorCode);
        this.isOperational = false;
    }
}

module.exports = {
    AppError,
    BadRequestError,
    UnauthorizedError,
    ForbiddenError,
    NotFoundError,
    ConflictError,
    TooManyRequestsError,
    InternalError,
};
