'use strict';

const mongoose = require('mongoose');

const notificationSchema = new mongoose.Schema(
    {
        user_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
            index: true,
        },
        type: {
            type: String,
            enum: [
                'new_message',
                'mention',
                'group_added',
                'group_removed',
                'incoming_call',
                'missed_call',
                'friend_request',
                'system',
            ],
            required: true,
            index: true,
        },
        title: {
            type: String,
            required: true,
        },
        body: {
            type: String,
            required: true,
        },
        data: {
            conversation_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Conversation' },
            message_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Message' },
            sender_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
            group_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Conversation' },
            extra: { type: mongoose.Schema.Types.Mixed },
        },
        read: {
            type: Boolean,
            default: false,
            index: true,
        },
        push_sent: {
            type: Boolean,
            default: false,
        },
        push_sent_at: {
            type: Date,
        },
    },
    {
        timestamps: { createdAt: 'created_at', updatedAt: 'updated_at' },
    },
);

notificationSchema.index({ user_id: 1, read: 1, created_at: -1 });
notificationSchema.index({ created_at: 1 }, { expireAfterSeconds: 2592000 }); // 30 days TTL

const Notification = mongoose.model('Notification', notificationSchema);

module.exports = Notification;
