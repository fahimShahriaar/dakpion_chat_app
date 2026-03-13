'use strict';

const BaseRepository = require('./BaseRepository');
const Report = require('../models/Report');

class ReportRepository extends BaseRepository {
    constructor() {
        super(Report);
    }

    async getPendingReports(page = 1, limit = 30) {
        return this.paginate(
            { status: { $in: ['pending', 'reviewing'] } },
            page,
            limit,
            {
                sort: { created_at: -1 },
                populate: [
                    { path: 'reporter_id', select: 'username display_name' },
                    { path: 'reported_user_id', select: 'username display_name' },
                ],
            },
        );
    }

    async resolveReport(reportId, reviewerId, resolution) {
        return this.updateById(reportId, {
            status: 'resolved',
            reviewed_by: reviewerId,
            resolution: {
                ...resolution,
                resolved_at: new Date(),
            },
        });
    }

    async getUserReports(userId) {
        return this.find(
            { reported_user_id: userId },
            { sort: { created_at: -1 } },
        );
    }
}

module.exports = new ReportRepository();
