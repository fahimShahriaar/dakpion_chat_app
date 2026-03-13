'use strict';

const mongoose = require('mongoose');

const conversationSchema = new mongoose.Schema(
    {
        type: {
            type: String,
            enum: ['private', 'group'],
            required: true,
            index: true,
        },
        participants: [
            {
                user_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
                joined_at: { type: Date, default: Date.now },
                role: { type: String, enum: ['member', 'admin', 'owner'], default: 'member' },
                muted_until: { type: Date, default: null },
                last_read_message_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Message', default: null },
                unread_count: { type: Number, default: 0 },
            },
        ],
        // Group-specific fields
        group_info: {
            group_name: { type: String, maxlength: 100 },
            description: { type: String, maxlength: 500 },
            profile_picture: { type: String },
            created_by: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
            invite_link: { type: String },
            max_members: { type: Number, default: 500 },
            is_public: { type: Boolean, default: false },
        },
        last_message: {
            message_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Message' },
            content: { type: String },
            sender_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
            message_type: { type: String },
            timestamp: { type: Date },
        },
        is_active: {
            type: Boolean,
            default: true,
            index: true,
        },
        pinned_messages: [
            {
                type: mongoose.Schema.Types.ObjectId,
                ref: 'Message',
            },
        ],
        metadata: {
            total_messages: { type: Number, default: 0 },
            media_count: { type: Number, default: 0 },
        },
    },
    {
        timestamps: { createdAt: 'created_at', updatedAt: 'updated_at' },
    },
);

// Compound indexes for efficient queries
conversationSchema.index({ 'participants.user_id': 1, updated_at: -1 });
conversationSchema.index({ type: 1, 'participants.user_id': 1 });
conversationSchema.index({ 'last_message.timestamp': -1 });
conversationSchema.index(
    { 'participants.user_id': 1, type: 1 },
    { partialFilterExpression: { type: 'private' } },
);

// Virtual for member count
conversationSchema.virtual('member_count').get(function () {
    return this.participants ? this.participants.length : 0;
});

// Find private conversation between two users
conversationSchema.statics.findPrivateConversation = async function (userId1, userId2) {
    return this.findOne({
        type: 'private',
        is_active: true,
        'participants.user_id': { $all: [userId1, userId2] },
        $expr: { $eq: [{ $size: '$participants' }, 2] },
    });
};

const Conversation = mongoose.model('Conversation', conversationSchema);

module.exports = Conversation;
