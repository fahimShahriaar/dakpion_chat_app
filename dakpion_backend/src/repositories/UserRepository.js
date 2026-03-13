'use strict';

const BaseRepository = require('./BaseRepository');
const User = require('../models/User');

class UserRepository extends BaseRepository {
    constructor() {
        super(User);
    }

    async findByEmail(email) {
        return this.model.findOne({ email: email.toLowerCase() }).select('+password +failed_login_attempts +account_locked_until');
    }

    async findByUsername(username) {
        return this.model.findOne({ username });
    }

    async findByPhone(phone) {
        return this.model.findOne({ phone });
    }

    async findWithPassword(filter) {
        return this.model.findOne(filter).select('+password +failed_login_attempts +account_locked_until');
    }

    async searchUsers(query, limit = 20, excludeIds = []) {
        return this.model
            .find({
                $and: [
                    { _id: { $nin: excludeIds } },
                    { status: 'active' },
                    {
                        $or: [
                            { username: { $regex: query, $options: 'i' } },
                            { display_name: { $regex: query, $options: 'i' } },
                        ],
                    },
                ],
            })
            .limit(limit)
            .select('username display_name profile_picture bio status');
    }

    async updateLastSeen(userId) {
        return this.updateById(userId, { last_seen: new Date() });
    }

    async addRefreshToken(userId, tokenData) {
        return this.model.findByIdAndUpdate(userId, {
            $push: { refresh_tokens: tokenData },
        });
    }

    async removeRefreshToken(userId, token) {
        return this.model.findByIdAndUpdate(userId, {
            $pull: { refresh_tokens: { token } },
        });
    }

    async removeAllRefreshTokens(userId) {
        return this.model.findByIdAndUpdate(userId, {
            $set: { refresh_tokens: [] },
        });
    }

    async incrementFailedLogins(userId) {
        const user = await this.model.findByIdAndUpdate(
            userId,
            { $inc: { failed_login_attempts: 1 } },
            { new: true, select: '+failed_login_attempts' },
        );
        // Lock after 5 failed attempts for 30 minutes
        if (user.failed_login_attempts >= 5) {
            await this.updateById(userId, {
                account_locked_until: new Date(Date.now() + 30 * 60 * 1000),
            });
        }
        return user;
    }

    async resetFailedLogins(userId) {
        return this.updateById(userId, {
            failed_login_attempts: 0,
            account_locked_until: null,
        });
    }

    async addDevice(userId, deviceData) {
        // Remove existing device entry if same device_id, then add new
        await this.model.findByIdAndUpdate(userId, {
            $pull: { devices: { device_id: deviceData.device_id } },
        });
        return this.model.findByIdAndUpdate(userId, {
            $push: { devices: deviceData },
        });
    }

    async getActiveDevices(userId) {
        const user = await this.model.findById(userId).select('devices');
        return user ? user.devices : [];
    }

    async getUsersByIds(ids, select = 'username display_name profile_picture status') {
        return this.model.find({ _id: { $in: ids } }).select(select);
    }

    async getOnlineUsers(userIds) {
        return this.model
            .find({
                _id: { $in: userIds },
                last_seen: { $gte: new Date(Date.now() - 5 * 60 * 1000) },
            })
            .select('_id username display_name');
    }
}

module.exports = new UserRepository();
