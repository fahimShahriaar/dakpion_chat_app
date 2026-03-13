'use strict';

const { S3Client, PutObjectCommand, GetObjectCommand, DeleteObjectCommand } = require('@aws-sdk/client-s3');
const { getSignedUrl } = require('@aws-sdk/s3-request-presigner');
const sharp = require('sharp');
const path = require('path');
const crypto = require('crypto');
const config = require('../config');
const mediaRepository = require('../repositories/MediaRepository');
const { BadRequestError } = require('../utils/errors');
const logger = require('../utils/logger');

const ALLOWED_MIME_TYPES = {
    image: ['image/jpeg', 'image/png', 'image/gif', 'image/webp'],
    video: ['video/mp4', 'video/webm', 'video/quicktime'],
    audio: ['audio/mpeg', 'audio/wav', 'audio/ogg', 'audio/aac'],
    document: [
        'application/pdf',
        'application/msword',
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'application/vnd.ms-excel',
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        'text/plain',
        'application/zip',
    ],
};

class MediaService {
    constructor() {
        this.s3Client = new S3Client({
            region: config.aws.region,
            credentials: {
                accessKeyId: config.aws.accessKeyId || '',
                secretAccessKey: config.aws.secretAccessKey || '',
            },
        });
    }

    _getMediaType(mimeType) {
        for (const [type, mimes] of Object.entries(ALLOWED_MIME_TYPES)) {
            if (mimes.includes(mimeType)) return type;
        }
        return null;
    }

    _generateStorageKey(uploaderId, fileName) {
        const ext = path.extname(fileName);
        const hash = crypto.randomBytes(16).toString('hex');
        const date = new Date().toISOString().split('T')[0].replace(/-/g, '/');
        return `uploads/${date}/${uploaderId}/${hash}${ext}`;
    }

    validateFile(mimeType, fileSize) {
        const mediaType = this._getMediaType(mimeType);
        if (!mediaType) throw new BadRequestError('Unsupported file type');
        if (fileSize > config.app.maxFileSize) {
            throw new BadRequestError(`File exceeds maximum size of ${config.app.maxFileSize} bytes`);
        }
        return mediaType;
    }

    async generatePresignedUploadUrl(uploaderId, fileName, mimeType, fileSize, conversationId) {
        const mediaType = this.validateFile(mimeType, fileSize);
        const key = this._generateStorageKey(uploaderId, fileName);

        const command = new PutObjectCommand({
            Bucket: config.aws.s3.bucketName,
            Key: key,
            ContentType: mimeType,
            ContentLength: fileSize,
            Metadata: {
                'uploader-id': uploaderId.toString(),
                'original-name': fileName,
            },
        });

        const presignedUrl = await getSignedUrl(this.s3Client, command, {
            expiresIn: config.aws.s3.presignedUrlExpiry,
        });

        // Create media record
        const media = await mediaRepository.create({
            uploader_id: uploaderId,
            conversation_id: conversationId,
            file_name: path.basename(key),
            original_name: fileName,
            mime_type: mimeType,
            file_size: fileSize,
            media_type: mediaType,
            storage: {
                bucket: config.aws.s3.bucketName,
                key,
            },
            upload_status: 'pending',
        });

        return {
            media_id: media._id,
            upload_url: presignedUrl,
            storage_key: key,
            expires_in: config.aws.s3.presignedUrlExpiry,
        };
    }

    async confirmUpload(mediaId, uploaderId) {
        const media = await mediaRepository.findById(mediaId);
        if (!media) throw new BadRequestError('Media not found');
        if (media.uploader_id.toString() !== uploaderId.toString()) {
            throw new BadRequestError('Not authorized');
        }

        // Generate thumbnail for images
        let thumbnailKey;
        if (media.media_type === 'image') {
            thumbnailKey = await this._generateThumbnail(media.storage.key, media.storage.bucket);
        }

        const updateData = {
            upload_status: 'completed',
            'storage.url': `https://${media.storage.bucket}.s3.amazonaws.com/${media.storage.key}`,
        };

        if (thumbnailKey) {
            updateData['thumbnail.key'] = thumbnailKey;
            updateData['thumbnail.url'] = `https://${media.storage.bucket}.s3.amazonaws.com/${thumbnailKey}`;
        }

        return mediaRepository.updateById(mediaId, updateData);
    }

    async _generateThumbnail(sourceKey, bucket) {
        try {
            const getCommand = new GetObjectCommand({ Bucket: bucket, Key: sourceKey });
            const response = await this.s3Client.send(getCommand);
            const chunks = [];
            for await (const chunk of response.Body) {
                chunks.push(chunk);
            }
            const buffer = Buffer.concat(chunks);

            const thumbnail = await sharp(buffer)
                .resize(200, 200, { fit: 'cover' })
                .jpeg({ quality: 70 })
                .toBuffer();

            const thumbnailKey = sourceKey.replace(/(\.[^.]+)$/, '_thumb.jpg');

            const putCommand = new PutObjectCommand({
                Bucket: bucket,
                Key: thumbnailKey,
                Body: thumbnail,
                ContentType: 'image/jpeg',
            });
            await this.s3Client.send(putCommand);

            return thumbnailKey;
        } catch (error) {
            logger.error('Thumbnail generation failed:', error.message);
            return null;
        }
    }

    async generatePresignedDownloadUrl(storageKey) {
        const command = new GetObjectCommand({
            Bucket: config.aws.s3.bucketName,
            Key: storageKey,
        });

        return getSignedUrl(this.s3Client, command, {
            expiresIn: config.aws.s3.presignedUrlExpiry,
        });
    }

    async deleteMedia(mediaId) {
        const media = await mediaRepository.findById(mediaId);
        if (!media) return;

        try {
            await this.s3Client.send(new DeleteObjectCommand({
                Bucket: media.storage.bucket,
                Key: media.storage.key,
            }));
            if (media.thumbnail && media.thumbnail.key) {
                await this.s3Client.send(new DeleteObjectCommand({
                    Bucket: media.storage.bucket,
                    Key: media.thumbnail.key,
                }));
            }
        } catch (error) {
            logger.error('S3 delete error:', error.message);
        }

        return mediaRepository.deleteById(mediaId);
    }

    async getConversationMedia(conversationId, mediaType, page, limit) {
        return mediaRepository.getConversationMedia(conversationId, mediaType, page, limit);
    }

    // Chunk upload support
    async initiateChunkUpload(uploaderId, fileName, mimeType, totalSize, chunkSize, conversationId) {
        const mediaType = this.validateFile(mimeType, totalSize);
        const key = this._generateStorageKey(uploaderId, fileName);
        const totalChunks = Math.ceil(totalSize / chunkSize);

        const media = await mediaRepository.create({
            uploader_id: uploaderId,
            conversation_id: conversationId,
            file_name: path.basename(key),
            original_name: fileName,
            mime_type: mimeType,
            file_size: totalSize,
            media_type: mediaType,
            storage: {
                bucket: config.aws.s3.bucketName,
                key,
            },
            upload_status: 'uploading',
            chunks: {
                total: totalChunks,
                uploaded: 0,
                chunk_size: chunkSize,
            },
        });

        return {
            media_id: media._id,
            total_chunks: totalChunks,
        };
    }
}

module.exports = new MediaService();
