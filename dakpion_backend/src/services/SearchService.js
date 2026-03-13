'use strict';

const elasticsearchClient = require('../config/elasticsearch');
const logger = require('../utils/logger');

class SearchService {
    _getClient() {
        return elasticsearchClient.getClient();
    }

    // Index a message for search
    async indexMessage(message) {
        const client = this._getClient();
        if (!client) return;

        try {
            await client.index({
                index: 'dakpion_messages',
                id: message._id.toString(),
                document: {
                    conversation_id: message.conversation_id.toString(),
                    sender_id: message.sender_id.toString(),
                    content: message.content,
                    message_type: message.message_type,
                    timestamp: message.created_at,
                    status: message.status,
                },
            });
        } catch (error) {
            logger.error('Failed to index message:', error.message);
        }
    }

    // Index a user for search
    async indexUser(user) {
        const client = this._getClient();
        if (!client) return;

        try {
            await client.index({
                index: 'dakpion_users',
                id: user._id.toString(),
                document: {
                    username: user.username,
                    display_name: user.display_name,
                    email: user.email,
                    bio: user.bio,
                    created_at: user.created_at,
                },
            });
        } catch (error) {
            logger.error('Failed to index user:', error.message);
        }
    }

    // Index a group for search
    async indexGroup(conversation) {
        const client = this._getClient();
        if (!client) return;

        try {
            await client.index({
                index: 'dakpion_groups',
                id: conversation._id.toString(),
                document: {
                    group_name: conversation.group_info.group_name,
                    description: conversation.group_info.description,
                    created_by: conversation.group_info.created_by.toString(),
                    created_at: conversation.created_at,
                    member_count: conversation.participants.length,
                },
            });
        } catch (error) {
            logger.error('Failed to index group:', error.message);
        }
    }

    // Search messages within a conversation or across user's conversations
    async searchMessages(query, options = {}) {
        const client = this._getClient();
        if (!client) return { hits: [], total: 0 };

        const {
            conversationId,
            conversationIds,
            from = 0,
            size = 20,
        } = options;

        const must = [
            {
                multi_match: {
                    query,
                    fields: ['content'],
                    type: 'best_fields',
                    fuzziness: 'AUTO',
                },
            },
        ];

        const filter = [];
        if (conversationId) {
            filter.push({ term: { conversation_id: conversationId } });
        } else if (conversationIds && conversationIds.length > 0) {
            filter.push({ terms: { conversation_id: conversationIds } });
        }

        try {
            const result = await client.search({
                index: 'dakpion_messages',
                body: {
                    query: { bool: { must, filter } },
                    sort: [{ timestamp: { order: 'desc' } }],
                    from,
                    size,
                    highlight: {
                        fields: { content: {} },
                    },
                },
            });

            return {
                hits: result.hits.hits.map((hit) => ({
                    ...hit._source,
                    _id: hit._id,
                    highlight: hit.highlight,
                })),
                total: result.hits.total.value,
            };
        } catch (error) {
            logger.error('Search messages error:', error.message);
            return { hits: [], total: 0 };
        }
    }

    // Search users
    async searchUsers(query, from = 0, size = 20) {
        const client = this._getClient();
        if (!client) return { hits: [], total: 0 };

        try {
            const result = await client.search({
                index: 'dakpion_users',
                body: {
                    query: {
                        multi_match: {
                            query,
                            fields: ['username^3', 'display_name^2', 'bio'],
                            type: 'best_fields',
                            fuzziness: 'AUTO',
                        },
                    },
                    from,
                    size,
                },
            });

            return {
                hits: result.hits.hits.map((hit) => ({
                    ...hit._source,
                    _id: hit._id,
                })),
                total: result.hits.total.value,
            };
        } catch (error) {
            logger.error('Search users error:', error.message);
            return { hits: [], total: 0 };
        }
    }

    // Search groups
    async searchGroups(query, from = 0, size = 20) {
        const client = this._getClient();
        if (!client) return { hits: [], total: 0 };

        try {
            const result = await client.search({
                index: 'dakpion_groups',
                body: {
                    query: {
                        multi_match: {
                            query,
                            fields: ['group_name^3', 'description'],
                            type: 'best_fields',
                            fuzziness: 'AUTO',
                        },
                    },
                    from,
                    size,
                },
            });

            return {
                hits: result.hits.hits.map((hit) => ({
                    ...hit._source,
                    _id: hit._id,
                })),
                total: result.hits.total.value,
            };
        } catch (error) {
            logger.error('Search groups error:', error.message);
            return { hits: [], total: 0 };
        }
    }

    // Remove document from index
    async removeDocument(index, id) {
        const client = this._getClient();
        if (!client) return;

        try {
            await client.delete({ index: `dakpion_${index}`, id });
        } catch (error) {
            logger.error(`Failed to remove document from ${index}:`, error.message);
        }
    }
}

module.exports = new SearchService();
