'use strict';

const moderationService = require('../services/ModerationService');
const userService = require('../services/UserService');
const analyticsService = require('../services/AnalyticsService');
const { apiResponse, asyncHandler } = require('../utils/helpers');

// Reports
const createReport = asyncHandler(async (req, res) => {
    const report = await moderationService.createReport(req.userId, req.body);
    return apiResponse(res, 201, report, 'Report submitted');
});

const getPendingReports = asyncHandler(async (req, res) => {
    const page = parseInt(req.query.page, 10) || 1;
    const limit = parseInt(req.query.limit, 10) || 30;
    const result = await moderationService.getPendingReports(page, limit);
    return apiResponse(res, 200, result);
});

const reviewReport = asyncHandler(async (req, res) => {
    const result = await moderationService.reviewReport(req.params.id, req.userId, req.body);
    return apiResponse(res, 200, result, 'Report reviewed');
});

// Admin user management
const getUsers = asyncHandler(async (req, res) => {
    const page = parseInt(req.query.page, 10) || 1;
    const limit = parseInt(req.query.limit, 10) || 20;
    const result = await userService.getUsers(page, limit);
    return apiResponse(res, 200, result);
});

const banUser = asyncHandler(async (req, res) => {
    await moderationService.banUser(req.userId, req.params.id, req.body.reason);
    return apiResponse(res, 200, null, 'User banned');
});

const unbanUser = asyncHandler(async (req, res) => {
    await moderationService.unbanUser(req.userId, req.params.id);
    return apiResponse(res, 200, null, 'User unbanned');
});

// Analytics
const getDashboardStats = asyncHandler(async (req, res) => {
    const stats = await analyticsService.getDashboardStats();
    return apiResponse(res, 200, stats);
});

const getMessageStats = asyncHandler(async (req, res) => {
    const days = parseInt(req.query.days, 10) || 30;
    const stats = await analyticsService.getMessageStats(days);
    return apiResponse(res, 200, stats);
});

const getHourlyStats = asyncHandler(async (req, res) => {
    const stats = await analyticsService.getHourlyStats();
    return apiResponse(res, 200, stats);
});

module.exports = {
    createReport,
    getPendingReports,
    reviewReport,
    getUsers,
    banUser,
    unbanUser,
    getDashboardStats,
    getMessageStats,
    getHourlyStats,
};
