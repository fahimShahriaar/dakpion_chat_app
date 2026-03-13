'use strict';

const router = require('express').Router();
const chatController = require('../controllers/chatController');
const { authenticate } = require('../middlewares/auth');
const { messageLimiter } = require('../middlewares/rateLimiter');
const { sendMessageValidation, paginationValidation, mongoIdParam } = require('../middlewares/validators');

router.use(authenticate);

// Conversations
router.get('/', paginationValidation, chatController.getConversations);
router.post('/private', chatController.getOrCreatePrivateChat);
router.get('/:id', ...mongoIdParam('id'), chatController.getConversation);
router.put('/:id/mute', ...mongoIdParam('id'), chatController.muteConversation);

// Messages
router.get('/:id/messages', ...mongoIdParam('id'), chatController.getMessages);
router.post('/:id/messages', messageLimiter, ...mongoIdParam('id'), chatController.sendMessage);
router.put('/:id/messages/:messageId', chatController.editMessage);
router.delete('/:id/messages/:messageId', chatController.deleteMessage);
router.post('/:id/messages/read', ...mongoIdParam('id'), chatController.markAsRead);

// Reactions
router.post('/:id/messages/:messageId/reactions', chatController.addReaction);
router.delete('/:id/messages/:messageId/reactions', chatController.removeReaction);

// Pins
router.post('/:id/pin', ...mongoIdParam('id'), chatController.pinMessage);
router.delete('/:id/pin', ...mongoIdParam('id'), chatController.unpinMessage);

// Media
router.get('/:id/media', ...mongoIdParam('id'), chatController.getMediaMessages);

module.exports = router;
