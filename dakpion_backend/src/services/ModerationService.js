'use strict';

const reportRepository = require('../repositories/ReportRepository');
const userRepository = require('../repositories/UserRepository');
const { NotFoundError, BadRequestError } = require('../utils/errors');
const logger = require('../utils/logger');

class ModerationService {
    async createReport(reporterId, reportData) {
        return reportRepository.create({
            reporter_id: reporterId,
            reported_user_id: reportData.reported_user_id,
            reported_message_id: reportData.reported_message_id,
            reported_conversation_id: reportData.reported_conversation_id,
            reason: reportData.reason,
            description: reportData.description,
        });
    }

    async getPendingReports(page, limit) {
        return reportRepository.getPendingReports(page, limit);
    }

    async reviewReport(reportId, reviewerId, resolution) {
        const report = await reportRepository.findById(reportId);
        if (!report) throw new NotFoundError('Report not found');

        const result = await reportRepository.resolveReport(reportId, reviewerId, resolution);

        // Execute action if needed
        if (resolution.action_taken === 'user_suspended' && report.reported_user_id) {
            await userRepository.updateById(report.reported_user_id, { status: 'suspended' });
            logger.info(`User ${report.reported_user_id} suspended by admin ${reviewerId}`);
        } else if (resolution.action_taken === 'user_banned' && report.reported_user_id) {
            await userRepository.updateById(report.reported_user_id, { status: 'deleted' });
            logger.info(`User ${report.reported_user_id} banned by admin ${reviewerId}`);
        }

        return result;
    }

    async getUserReports(userId) {
        return reportRepository.getUserReports(userId);
    }

    async banUser(adminId, userId, reason) {
        const user = await userRepository.findById(userId);
        if (!user) throw new NotFoundError('User not found');

        await userRepository.updateById(userId, { status: 'suspended' });
        await userRepository.removeAllRefreshTokens(userId);

        logger.info(`User ${userId} banned by admin ${adminId}. Reason: ${reason}`);
        return true;
    }

    async unbanUser(adminId, userId) {
        const user = await userRepository.findById(userId);
        if (!user) throw new NotFoundError('User not found');

        await userRepository.updateById(userId, { status: 'active' });
        logger.info(`User ${userId} unbanned by admin ${adminId}`);
        return true;
    }

    // Simple spam detection
    async checkSpam(content) {
        // Basic heuristics - in production, integrate with ML service
        const spamPatterns = [
            /(.)\1{10,}/i, // Repeated characters
            /(https?:\/\/[^\s]+\s*){5,}/i, // Multiple URLs
        ];

        for (const pattern of spamPatterns) {
            if (pattern.test(content)) return true;
        }
        return false;
    }
}

module.exports = new ModerationService();
