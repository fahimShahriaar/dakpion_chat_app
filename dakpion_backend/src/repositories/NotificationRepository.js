'use strict';

const BaseRepository = require('./BaseRepository');
const Notification = require('../models/Notification');

class NotificationRepository extends BaseRepository {
    constructor() {
        super(Notification);
    }

    async getUserNotifications(userId, page = 1, limit = 30) {
        return this.paginate(
            { user_id: userId },
            page,
            limit,
            { sort: { created_at: -1 } },
        );
    }

    async getUnreadCount(userId) {
        return this.count({ user_id: userId, read: false });
    }

    async markAsRead(notificationId, userId) {
        return this.updateOne(
            { _id: notificationId, user_id: userId },
            { read: true },
        );
    }

    async markAllAsRead(userId) {
        return this.updateMany(
            { user_id: userId, read: false },
            { read: true },
        );
    }
}

module.exports = new NotificationRepository();
