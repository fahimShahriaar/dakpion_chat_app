'use strict';

const router = require('express').Router();
const adminController = require('../controllers/adminController');
const { authenticate, requireAdmin } = require('../middlewares/auth');
const { paginationValidation, mongoIdParam, createReportValidation } = require('../middlewares/validators');

// Report endpoint (available to all authenticated users)
router.post('/reports', authenticate, createReportValidation, adminController.createReport);

// Admin-only endpoints
router.use(authenticate, requireAdmin);

router.get('/reports', paginationValidation, adminController.getPendingReports);
router.put('/reports/:id', ...mongoIdParam('id'), adminController.reviewReport);

router.get('/users', paginationValidation, adminController.getUsers);
router.post('/users/:id/ban', ...mongoIdParam('id'), adminController.banUser);
router.post('/users/:id/unban', ...mongoIdParam('id'), adminController.unbanUser);

router.get('/analytics/dashboard', adminController.getDashboardStats);
router.get('/analytics/messages', adminController.getMessageStats);
router.get('/analytics/hourly', adminController.getHourlyStats);

module.exports = router;
