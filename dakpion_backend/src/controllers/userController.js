'use strict';

const userService = require('../services/UserService');
const { apiResponse, asyncHandler } = require('../utils/helpers');

const getProfile = asyncHandler(async (req, res) => {
    const user = await userService.getUserById(req.userId);
    return apiResponse(res, 200, user);
});

const getUserById = asyncHandler(async (req, res) => {
    const user = await userService.getUserById(req.params.id);
    return apiResponse(res, 200, user);
});

const updateProfile = asyncHandler(async (req, res) => {
    const user = await userService.updateProfile(req.userId, req.body);
    return apiResponse(res, 200, user, 'Profile updated');
});

const changePassword = asyncHandler(async (req, res) => {
    await userService.changePassword(req.userId, req.body.current_password, req.body.new_password);
    return apiResponse(res, 200, null, 'Password changed');
});

const searchUsers = asyncHandler(async (req, res) => {
    const users = await userService.searchUsers(req.query.q, req.userId, parseInt(req.query.limit, 10) || 20);
    return apiResponse(res, 200, users);
});

const getUsers = asyncHandler(async (req, res) => {
    const page = parseInt(req.query.page, 10) || 1;
    const limit = parseInt(req.query.limit, 10) || 20;
    const result = await userService.getUsers(page, limit);
    return apiResponse(res, 200, result);
});

const blockUser = asyncHandler(async (req, res) => {
    await userService.blockUser(req.userId, req.params.id);
    return apiResponse(res, 200, null, 'User blocked');
});

const unblockUser = asyncHandler(async (req, res) => {
    await userService.unblockUser(req.userId, req.params.id);
    return apiResponse(res, 200, null, 'User unblocked');
});

const getDevices = asyncHandler(async (req, res) => {
    const devices = await userService.getActiveDevices(req.userId);
    return apiResponse(res, 200, devices);
});

module.exports = {
    getProfile,
    getUserById,
    updateProfile,
    changePassword,
    searchUsers,
    getUsers,
    blockUser,
    unblockUser,
    getDevices,
};
