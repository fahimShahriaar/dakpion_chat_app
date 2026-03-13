'use strict';

const userRepository = require('../repositories/UserRepository');
const { NotFoundError, BadRequestError } = require('../utils/errors');
const { sanitizeUser, buildPaginationMeta } = require('../utils/helpers');

class UserService {
    async getUserById(userId) {
        const user = await userRepository.findById(userId);
        if (!user) throw new NotFoundError('User not found');
        return sanitizeUser(user);
    }

    async getUserProfile(userId) {
        const user = await userRepository.findById(userId);
        if (!user) throw new NotFoundError('User not found');
        return sanitizeUser(user);
    }

    async updateProfile(userId, updates) {
        const allowedUpdates = ['display_name', 'bio', 'profile_picture', 'phone', 'settings'];
        const filteredUpdates = {};
        for (const key of allowedUpdates) {
            if (updates[key] !== undefined) filteredUpdates[key] = updates[key];
        }

        if (Object.keys(filteredUpdates).length === 0) {
            throw new BadRequestError('No valid fields to update');
        }

        const user = await userRepository.updateById(userId, filteredUpdates);
        if (!user) throw new NotFoundError('User not found');
        return sanitizeUser(user);
    }

    async changePassword(userId, currentPassword, newPassword) {
        const user = await userRepository.findWithPassword({ _id: userId });
        if (!user) throw new NotFoundError('User not found');

        const isValid = await user.comparePassword(currentPassword);
        if (!isValid) throw new BadRequestError('Current password is incorrect');

        user.password = newPassword;
        await user.save();
        return true;
    }

    async searchUsers(query, currentUserId, limit = 20) {
        const users = await userRepository.searchUsers(query, limit, [currentUserId]);
        return users.map(sanitizeUser);
    }

    async getUsers(page = 1, limit = 20, filter = {}) {
        const result = await userRepository.paginate(
            { status: { $ne: 'deleted' }, ...filter },
            page,
            limit,
            { sort: { created_at: -1 } },
        );

        return {
            users: result.docs.map(sanitizeUser),
            pagination: buildPaginationMeta(result.total, page, limit),
        };
    }

    async updateLastSeen(userId) {
        return userRepository.updateLastSeen(userId);
    }

    async registerDevice(userId, deviceData) {
        return userRepository.addDevice(userId, deviceData);
    }

    async getActiveDevices(userId) {
        return userRepository.getActiveDevices(userId);
    }

    async blockUser(blockerId, blockedId) {
        // Implementation: Add to blocked list in Redis for fast lookup
        // and persist in database
        const redisClient = require('../config/redis').getClient();
        if (redisClient) {
            await redisClient.sadd(`blocked:${blockerId}`, blockedId);
        }
        return true;
    }

    async unblockUser(blockerId, blockedId) {
        const redisClient = require('../config/redis').getClient();
        if (redisClient) {
            await redisClient.srem(`blocked:${blockerId}`, blockedId);
        }
        return true;
    }

    async isBlocked(userId, targetId) {
        const redisClient = require('../config/redis').getClient();
        if (redisClient) {
            return redisClient.sismember(`blocked:${userId}`, targetId);
        }
        return false;
    }

    async suspendUser(userId) {
        return userRepository.updateById(userId, { status: 'suspended' });
    }

    async activateUser(userId) {
        return userRepository.updateById(userId, { status: 'active' });
    }

    async deleteUser(userId) {
        return userRepository.updateById(userId, { status: 'deleted' });
    }
}

module.exports = new UserService();
