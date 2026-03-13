'use strict';

const searchService = require('../services/SearchService');
const conversationRepository = require('../repositories/ConversationRepository');
const { apiResponse, asyncHandler } = require('../utils/helpers');

const search = asyncHandler(async (req, res) => {
    const { q, type, from, size } = req.query;

    if (type === 'users') {
        const result = await searchService.searchUsers(q, from, size);
        return apiResponse(res, 200, result);
    }

    if (type === 'groups') {
        const result = await searchService.searchGroups(q, from, size);
        return apiResponse(res, 200, result);
    }

    // Default: search messages across user's conversations
    const conversations = await conversationRepository.findUserConversations(req.userId, 1, 200);
    const conversationIds = conversations.docs.map((c) => c._id.toString());

    const result = await searchService.searchMessages(q, {
        conversationIds,
        from,
        size,
    });
    return apiResponse(res, 200, result);
});

const searchInConversation = asyncHandler(async (req, res) => {
    const { q, from, size } = req.query;
    const result = await searchService.searchMessages(q, {
        conversationId: req.params.conversationId,
        from,
        size,
    });
    return apiResponse(res, 200, result);
});

module.exports = {
    search,
    searchInConversation,
};
