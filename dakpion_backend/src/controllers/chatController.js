'use strict';

const chatService = require('../services/ChatService');
const { apiResponse, asyncHandler } = require('../utils/helpers');

const getConversations = asyncHandler(async (req, res) => {
    const page = parseInt(req.query.page, 10) || 1;
    const limit = parseInt(req.query.limit, 10) || 30;
    const conversations = await chatService.getUserConversations(req.userId, page, limit);
    return apiResponse(res, 200, conversations);
});

const getConversation = asyncHandler(async (req, res) => {
    const conversation = await chatService.getConversation(req.params.id, req.userId);
    return apiResponse(res, 200, conversation);
});

const getOrCreatePrivateChat = asyncHandler(async (req, res) => {
    const conversation = await chatService.getOrCreatePrivateConversation(
        req.userId,
        req.body.user_id,
    );
    return apiResponse(res, 200, conversation);
});

const getMessages = asyncHandler(async (req, res) => {
    const options = {
        limit: parseInt(req.query.limit, 10) || 50,
        before: req.query.before ? parseInt(req.query.before, 10) : undefined,
        after: req.query.after ? parseInt(req.query.after, 10) : undefined,
        messageTypes: req.query.types ? req.query.types.split(',') : undefined,
    };
    const messages = await chatService.getConversationMessages(req.params.id, req.userId, options);
    return apiResponse(res, 200, messages);
});

const sendMessage = asyncHandler(async (req, res) => {
    const message = await chatService.sendMessage(req.userId, req.params.id, req.body);
    return apiResponse(res, 201, message, 'Message sent');
});

const editMessage = asyncHandler(async (req, res) => {
    const message = await chatService.editMessage(req.params.messageId, req.userId, req.body.content);
    return apiResponse(res, 200, message, 'Message edited');
});

const deleteMessage = asyncHandler(async (req, res) => {
    await chatService.deleteMessage(req.params.messageId, req.userId, req.body.for_everyone);
    return apiResponse(res, 200, null, 'Message deleted');
});

const markAsRead = asyncHandler(async (req, res) => {
    await chatService.markAsRead(req.params.id, req.userId, req.body.message_id);
    return apiResponse(res, 200, null, 'Messages marked as read');
});

const addReaction = asyncHandler(async (req, res) => {
    const message = await chatService.addReaction(req.params.messageId, req.userId, req.body.emoji);
    return apiResponse(res, 200, message);
});

const removeReaction = asyncHandler(async (req, res) => {
    const message = await chatService.removeReaction(req.params.messageId, req.userId);
    return apiResponse(res, 200, message);
});

const pinMessage = asyncHandler(async (req, res) => {
    await chatService.pinMessage(req.params.id, req.userId, req.body.message_id);
    return apiResponse(res, 200, null, 'Message pinned');
});

const unpinMessage = asyncHandler(async (req, res) => {
    await chatService.unpinMessage(req.params.id, req.userId, req.body.message_id);
    return apiResponse(res, 200, null, 'Message unpinned');
});

const muteConversation = asyncHandler(async (req, res) => {
    await chatService.muteConversation(req.params.id, req.userId, req.body.duration);
    return apiResponse(res, 200, null, 'Conversation muted');
});

const getMediaMessages = asyncHandler(async (req, res) => {
    const page = parseInt(req.query.page, 10) || 1;
    const limit = parseInt(req.query.limit, 10) || 20;
    const messages = await chatService.getMediaMessages(
        req.params.id,
        req.userId,
        req.query.type,
        page,
        limit,
    );
    return apiResponse(res, 200, messages);
});

module.exports = {
    getConversations,
    getConversation,
    getOrCreatePrivateChat,
    getMessages,
    sendMessage,
    editMessage,
    deleteMessage,
    markAsRead,
    addReaction,
    removeReaction,
    pinMessage,
    unpinMessage,
    muteConversation,
    getMediaMessages,
};
