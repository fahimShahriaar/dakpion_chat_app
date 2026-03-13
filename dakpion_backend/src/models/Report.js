'use strict';

const mongoose = require('mongoose');

const reportSchema = new mongoose.Schema(
    {
        reporter_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
            index: true,
        },
        reported_user_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            index: true,
        },
        reported_message_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Message',
            index: true,
        },
        reported_conversation_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Conversation',
        },
        reason: {
            type: String,
            enum: ['spam', 'harassment', 'hate_speech', 'violence', 'nudity', 'misinformation', 'other'],
            required: true,
        },
        description: {
            type: String,
            maxlength: 1000,
        },
        status: {
            type: String,
            enum: ['pending', 'reviewing', 'resolved', 'dismissed'],
            default: 'pending',
            index: true,
        },
        reviewed_by: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
        },
        resolution: {
            action_taken: { type: String, enum: ['none', 'warning', 'content_removed', 'user_suspended', 'user_banned'] },
            notes: { type: String },
            resolved_at: { type: Date },
        },
    },
    {
        timestamps: { createdAt: 'created_at', updatedAt: 'updated_at' },
    },
);

reportSchema.index({ status: 1, created_at: -1 });

const Report = mongoose.model('Report', reportSchema);

module.exports = Report;
