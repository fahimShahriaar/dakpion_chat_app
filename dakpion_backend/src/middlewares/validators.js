'use strict';

const { body, param, query, validationResult } = require('express-validator');
const { BadRequestError } = require('../utils/errors');

// Validation result handler
function validate(req, res, next) {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        const messages = errors.array().map((e) => e.msg);
        return next(new BadRequestError(messages.join(', ')));
    }
    next();
}

// Auth validations
const registerValidation = [
    body('username').trim().isLength({ min: 3, max: 30 }).withMessage('Username must be 3-30 characters')
        .matches(/^[a-zA-Z0-9_]+$/).withMessage('Username can only contain letters, numbers, underscores'),
    body('email').isEmail().normalizeEmail().withMessage('Valid email required'),
    body('password').isLength({ min: 8 }).withMessage('Password must be at least 8 characters')
        .matches(/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)/).withMessage('Password must contain uppercase, lowercase, and number'),
    body('display_name').optional().trim().isLength({ max: 50 }),
    body('phone').optional().trim().isMobilePhone('any'),
    validate,
];

const loginValidation = [
    body('email').isEmail().normalizeEmail().withMessage('Valid email required'),
    body('password').notEmpty().withMessage('Password required'),
    validate,
];

// Message validations
const sendMessageValidation = [
    body('content').optional().trim().isLength({ max: 10000 }),
    body('message_type').optional().isIn(['text', 'image', 'video', 'audio', 'file', 'location', 'emoji', 'gif']),
    body('conversation_id').isMongoId().withMessage('Valid conversation ID required'),
    validate,
];

// Group validations
const createGroupValidation = [
    body('group_name').trim().isLength({ min: 1, max: 100 }).withMessage('Group name required (max 100 chars)'),
    body('description').optional().trim().isLength({ max: 500 }),
    body('member_ids').isArray({ min: 0 }).withMessage('member_ids must be an array'),
    body('member_ids.*').isMongoId().withMessage('Invalid member ID'),
    validate,
];

// Query validations
const paginationValidation = [
    query('page').optional().isInt({ min: 1 }).toInt(),
    query('limit').optional().isInt({ min: 1, max: 100 }).toInt(),
    validate,
];

// Param validations
const mongoIdParam = (paramName) => [
    param(paramName).isMongoId().withMessage(`Invalid ${paramName}`),
    validate,
];

// Report validations
const createReportValidation = [
    body('reason').isIn(['spam', 'harassment', 'hate_speech', 'violence', 'nudity', 'misinformation', 'other']),
    body('description').optional().trim().isLength({ max: 1000 }),
    body('reported_user_id').optional().isMongoId(),
    body('reported_message_id').optional().isMongoId(),
    validate,
];

// Search validation
const searchValidation = [
    query('q').trim().isLength({ min: 1, max: 200 }).withMessage('Search query required'),
    query('type').optional().isIn(['messages', 'users', 'groups']),
    query('from').optional().isInt({ min: 0 }).toInt(),
    query('size').optional().isInt({ min: 1, max: 100 }).toInt(),
    validate,
];

module.exports = {
    validate,
    registerValidation,
    loginValidation,
    sendMessageValidation,
    createGroupValidation,
    paginationValidation,
    mongoIdParam,
    createReportValidation,
    searchValidation,
};
