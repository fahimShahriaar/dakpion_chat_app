'use strict';

const mongoose = require('mongoose');

const mediaSchema = new mongoose.Schema(
    {
        uploader_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
            index: true,
        },
        conversation_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Conversation',
            index: true,
        },
        message_id: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Message',
            index: true,
        },
        file_name: {
            type: String,
            required: true,
        },
        original_name: {
            type: String,
            required: true,
        },
        mime_type: {
            type: String,
            required: true,
        },
        file_size: {
            type: Number,
            required: true,
        },
        media_type: {
            type: String,
            enum: ['image', 'video', 'audio', 'document'],
            required: true,
            index: true,
        },
        storage: {
            bucket: { type: String, required: true },
            key: { type: String, required: true, unique: true },
            url: { type: String },
            cdn_url: { type: String },
        },
        thumbnail: {
            key: { type: String },
            url: { type: String },
            cdn_url: { type: String },
        },
        dimensions: {
            width: { type: Number },
            height: { type: Number },
        },
        duration: {
            type: Number, // seconds, for audio/video
        },
        compression: {
            compressed: { type: Boolean, default: false },
            original_size: { type: Number },
            compressed_size: { type: Number },
        },
        upload_status: {
            type: String,
            enum: ['pending', 'uploading', 'processing', 'completed', 'failed'],
            default: 'pending',
            index: true,
        },
        chunks: {
            total: { type: Number },
            uploaded: { type: Number, default: 0 },
            chunk_size: { type: Number },
        },
        scan_status: {
            type: String,
            enum: ['pending', 'clean', 'infected', 'error'],
            default: 'pending',
        },
        metadata: {
            type: mongoose.Schema.Types.Mixed,
        },
    },
    {
        timestamps: { createdAt: 'created_at', updatedAt: 'updated_at' },
    },
);

mediaSchema.index({ uploader_id: 1, created_at: -1 });
mediaSchema.index({ conversation_id: 1, media_type: 1 });
mediaSchema.index({ 'storage.key': 1 });

const Media = mongoose.model('Media', mediaSchema);

module.exports = Media;
