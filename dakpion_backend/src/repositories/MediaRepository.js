'use strict';

const BaseRepository = require('./BaseRepository');
const Media = require('../models/Media');

class MediaRepository extends BaseRepository {
    constructor() {
        super(Media);
    }

    async findByStorageKey(key) {
        return this.findOne({ 'storage.key': key });
    }

    async updateUploadStatus(mediaId, status) {
        return this.updateById(mediaId, { upload_status: status });
    }

    async updateChunkProgress(mediaId, uploadedChunks) {
        return this.updateById(mediaId, { 'chunks.uploaded': uploadedChunks });
    }

    async getConversationMedia(conversationId, mediaType, page = 1, limit = 20) {
        const filter = { conversation_id: conversationId };
        if (mediaType) filter.media_type = mediaType;
        return this.paginate(filter, page, limit, { sort: { created_at: -1 } });
    }

    async getUserUploads(userId, page = 1, limit = 20) {
        return this.paginate(
            { uploader_id: userId },
            page,
            limit,
            { sort: { created_at: -1 } },
        );
    }
}

module.exports = new MediaRepository();
