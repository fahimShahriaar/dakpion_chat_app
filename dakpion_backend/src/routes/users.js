'use strict';

const router = require('express').Router();
const userController = require('../controllers/userController');
const { authenticate } = require('../middlewares/auth');
const { paginationValidation, mongoIdParam } = require('../middlewares/validators');

router.use(authenticate);

router.get('/me', userController.getProfile);
router.put('/me', userController.updateProfile);
router.put('/me/password', userController.changePassword);
router.get('/me/devices', userController.getDevices);

router.get('/search', userController.searchUsers);
router.get('/', paginationValidation, userController.getUsers);
router.get('/:id', ...mongoIdParam('id'), userController.getUserById);

router.post('/:id/block', ...mongoIdParam('id'), userController.blockUser);
router.delete('/:id/block', ...mongoIdParam('id'), userController.unblockUser);

module.exports = router;
