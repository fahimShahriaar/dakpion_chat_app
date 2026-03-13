'use strict';

const router = require('express').Router();
const mediaController = require('../controllers/mediaController');
const { authenticate } = require('../middlewares/auth');
const { uploadLimiter } = require('../middlewares/rateLimiter');

router.use(authenticate);

router.post('/upload-url', uploadLimiter, mediaController.getPresignedUploadUrl);
router.post('/chunk-upload', uploadLimiter, mediaController.initiateChunkUpload);
router.put('/:id/confirm', mediaController.confirmUpload);
router.get('/download', mediaController.getDownloadUrl);
router.delete('/:id', mediaController.deleteMedia);
router.get('/conversation/:conversationId', mediaController.getConversationMedia);

module.exports = router;
