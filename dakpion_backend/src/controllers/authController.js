'use strict';

const authService = require('../services/AuthService');
const { apiResponse, asyncHandler } = require('../utils/helpers');

const register = asyncHandler(async (req, res) => {
    const result = await authService.register(req.body);
    return apiResponse(res, 201, result, 'Registration successful');
});

const login = asyncHandler(async (req, res) => {
    const result = await authService.login({
        ...req.body,
        device_info: req.headers['user-agent'],
    });
    return apiResponse(res, 200, result, 'Login successful');
});

const refreshToken = asyncHandler(async (req, res) => {
    const { refreshToken: token } = req.body;
    const result = await authService.refreshToken(token);
    return apiResponse(res, 200, result, 'Token refreshed');
});

const logout = asyncHandler(async (req, res) => {
    const { refreshToken: token } = req.body;
    await authService.logout(req.userId, token);
    return apiResponse(res, 200, null, 'Logged out successfully');
});

const logoutAll = asyncHandler(async (req, res) => {
    await authService.logoutAll(req.userId);
    return apiResponse(res, 200, null, 'Logged out from all devices');
});

const verifyEmail = asyncHandler(async (req, res) => {
    await authService.verifyEmail(req.userId, req.body.code);
    return apiResponse(res, 200, null, 'Email verified');
});

const requestPasswordReset = asyncHandler(async (req, res) => {
    await authService.requestPasswordReset(req.body.email);
    return apiResponse(res, 200, null, 'If email exists, reset link has been sent');
});

const resetPassword = asyncHandler(async (req, res) => {
    await authService.resetPassword(req.body.token, req.body.password);
    return apiResponse(res, 200, null, 'Password reset successful');
});

module.exports = {
    register,
    login,
    refreshToken,
    logout,
    logoutAll,
    verifyEmail,
    requestPasswordReset,
    resetPassword,
};
