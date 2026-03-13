'use strict';

const mongoose = require('mongoose');

const messageSchema = new mongoose.Schema(
    {
        conversation_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Conversation',
            required: true,
            index: true,
        },
        sender_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
            index: true,
        },
        content: {
            type: String,
            maxlength: 10000,
        },
        message_type: {
            type: String,
            enum: ['text', 'image', 'video', 'audio', 'file', 'location', 'emoji', 'gif', 'system'],
            default: 'text',
            index: true,
        },
        media: {
            url: { type: String },
            thumbnail_url: { type: String },
            file_name: { type: String },
            file_size: { type: Number },
            mime_type: { type: String },
            duration: { type: Number }, // for audio/video
            dimensions: {
                width: { type: Number },
                height: { type: Number },
            },
        },
        location: {
            latitude: { type: Number },
            longitude: { type: Number },
            address: { type: String },
        },
        status: {
            type: String,
            enum: ['sending', 'sent', 'delivered', 'read', 'failed'],
            default: 'sent',
            index: true,
        },
        delivery_status: [
            {
                user_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
                status: { type: String, enum: ['sent', 'delivered', 'read'] },
                timestamp: { type: Date },
            },
        ],
        reply_to: {
            message_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Message' },
            sender_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
            content: { type: String },
            message_type: { type: String },
        },
        forwarded_from: {
            message_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Message' },
            conversation_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Conversation' },
        },
        mentions: [
            {
                type: mongoose.Schema.Types.ObjectId,
                ref: 'User',
            },
        ],
        reactions: [
            {
                user_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
                emoji: { type: String },
                created_at: { type: Date, default: Date.now },
            },
        ],
        edited: {
            type: Boolean,
            default: false,
        },
        edited_at: {
            type: Date,
            default: null,
        },
        deleted_for: [
            {
                type: mongoose.Schema.Types.ObjectId,
                ref: 'User',
            },
        ],
        deleted_for_everyone: {
            type: Boolean,
            default: false,
        },
        // Sequence number for ordering within conversation
        sequence_number: {
            type: Number,
            required: true,
            index: true,
        },
        // Client-generated ID for deduplication
        client_message_id: {
            type: String,
            index: true,
        },
        // For E2E encryption readiness
        encryption: {
            encrypted: { type: Boolean, default: false },
            key_id: { type: String },
        },
    },
    {
        timestamps: { createdAt: 'created_at', updatedAt: 'updated_at' },
    },
);

// Compound indexes for efficient message retrieval
messageSchema.index({ conversation_id: 1, sequence_number: -1 });
messageSchema.index({ conversation_id: 1, created_at: -1 });
messageSchema.index({ sender_id: 1, created_at: -1 });
messageSchema.index({ conversation_id: 1, message_type: 1 });
messageSchema.index({ client_message_id: 1, sender_id: 1 }, { unique: true, sparse: true });

// TTL index for message retention (optional, configurable)
// messageSchema.index({ created_at: 1 }, { expireAfterSeconds: 31536000 }); // 365 days

const Message = mongoose.model('Message', messageSchema);

module.exports = Message;
