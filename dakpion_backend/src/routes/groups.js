'use strict';

const router = require('express').Router();
const groupController = require('../controllers/groupController');
const { authenticate } = require('../middlewares/auth');
const { createGroupValidation, mongoIdParam } = require('../middlewares/validators');

router.use(authenticate);

router.post('/', createGroupValidation, groupController.createGroup);
router.get('/my', groupController.getUserGroups);
router.get('/:id', ...mongoIdParam('id'), groupController.getGroup);
router.put('/:id', ...mongoIdParam('id'), groupController.updateGroup);
router.get('/:id/members', ...mongoIdParam('id'), groupController.getGroupMembers);
router.post('/:id/members', ...mongoIdParam('id'), groupController.addMembers);
router.delete('/:id/members/:userId', groupController.removeMember);
router.post('/:id/leave', ...mongoIdParam('id'), groupController.leaveGroup);
router.post('/:id/admins/promote', ...mongoIdParam('id'), groupController.promoteAdmin);
router.post('/:id/admins/demote', ...mongoIdParam('id'), groupController.demoteAdmin);

module.exports = router;
