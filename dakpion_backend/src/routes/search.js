'use strict';

const router = require('express').Router();
const searchController = require('../controllers/searchController');
const { authenticate } = require('../middlewares/auth');
const { searchValidation } = require('../middlewares/validators');

router.use(authenticate);

router.get('/', searchValidation, searchController.search);
router.get('/conversations/:conversationId', searchValidation, searchController.searchInConversation);

module.exports = router;
