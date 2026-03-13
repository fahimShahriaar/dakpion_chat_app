'use strict';

const notificationService = require('../services/NotificationService');
const { apiResponse, asyncHandler } = require('../utils/helpers');

const getNotifications = asyncHandler(async (req, res) => {
    const page = parseInt(req.query.page, 10) || 1;
    const limit = parseInt(req.query.limit, 10) || 30;
    const result = await notificationService.getUserNotifications(req.userId, page, limit);
    return apiResponse(res, 200, result);
});

const getUnreadCount = asyncHandler(async (req, res) => {
    const count = await notificationService.getUnreadCount(req.userId);
    return apiResponse(res, 200, { count });
});

const markAsRead = asyncHandler(async (req, res) => {
    await notificationService.markAsRead(req.params.id, req.userId);
    return apiResponse(res, 200, null, 'Notification marked as read');
});

const markAllAsRead = asyncHandler(async (req, res) => {
    await notificationService.markAllAsRead(req.userId);
    return apiResponse(res, 200, null, 'All notifications marked as read');
});

module.exports = {
    getNotifications,
    getUnreadCount,
    markAsRead,
    markAllAsRead,
};
