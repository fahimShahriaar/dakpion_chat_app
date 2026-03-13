'use strict';

const mediaService = require('../services/MediaService');
const { apiResponse, asyncHandler } = require('../utils/helpers');

const getPresignedUploadUrl = asyncHandler(async (req, res) => {
    const result = await mediaService.generatePresignedUploadUrl(
        req.userId,
        req.body.file_name,
        req.body.mime_type,
        req.body.file_size,
        req.body.conversation_id,
    );
    return apiResponse(res, 200, result);
});

const confirmUpload = asyncHandler(async (req, res) => {
    const media = await mediaService.confirmUpload(req.params.id, req.userId);
    return apiResponse(res, 200, media, 'Upload confirmed');
});

const getDownloadUrl = asyncHandler(async (req, res) => {
    const url = await mediaService.generatePresignedDownloadUrl(req.query.key);
    return apiResponse(res, 200, { url });
});

const deleteMedia = asyncHandler(async (req, res) => {
    await mediaService.deleteMedia(req.params.id);
    return apiResponse(res, 200, null, 'Media deleted');
});

const getConversationMedia = asyncHandler(async (req, res) => {
    const page = parseInt(req.query.page, 10) || 1;
    const limit = parseInt(req.query.limit, 10) || 20;
    const media = await mediaService.getConversationMedia(
        req.params.conversationId,
        req.query.type,
        page,
        limit,
    );
    return apiResponse(res, 200, media);
});

const initiateChunkUpload = asyncHandler(async (req, res) => {
    const result = await mediaService.initiateChunkUpload(
        req.userId,
        req.body.file_name,
        req.body.mime_type,
        req.body.total_size,
        req.body.chunk_size,
        req.body.conversation_id,
    );
    return apiResponse(res, 200, result);
});

module.exports = {
    getPresignedUploadUrl,
    confirmUpload,
    getDownloadUrl,
    deleteMedia,
    getConversationMedia,
    initiateChunkUpload,
};
