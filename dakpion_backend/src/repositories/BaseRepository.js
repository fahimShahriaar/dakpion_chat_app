'use strict';

class BaseRepository {
    constructor(model) {
        this.model = model;
    }

    async create(data) {
        return this.model.create(data);
    }

    async findById(id, selectFields) {
        const query = this.model.findById(id);
        if (selectFields) query.select(selectFields);
        return query.exec();
    }

    async findOne(filter, selectFields) {
        const query = this.model.findOne(filter);
        if (selectFields) query.select(selectFields);
        return query.exec();
    }

    async find(filter, options = {}) {
        const {
            select, sort, limit, skip, populate,
        } = options;

        let query = this.model.find(filter);
        if (select) query = query.select(select);
        if (sort) query = query.sort(sort);
        if (skip) query = query.skip(skip);
        if (limit) query = query.limit(limit);
        if (populate) query = query.populate(populate);
        return query.exec();
    }

    async updateById(id, update, options = {}) {
        return this.model.findByIdAndUpdate(id, update, {
            new: true,
            runValidators: true,
            ...options,
        });
    }

    async updateOne(filter, update, options = {}) {
        return this.model.findOneAndUpdate(filter, update, {
            new: true,
            runValidators: true,
            ...options,
        });
    }

    async updateMany(filter, update) {
        return this.model.updateMany(filter, update);
    }

    async deleteById(id) {
        return this.model.findByIdAndDelete(id);
    }

    async deleteMany(filter) {
        return this.model.deleteMany(filter);
    }

    async count(filter) {
        return this.model.countDocuments(filter);
    }

    async exists(filter) {
        const doc = await this.model.exists(filter);
        return !!doc;
    }

    async paginate(filter, page = 1, limit = 20, options = {}) {
        const skip = (page - 1) * limit;
        const [docs, total] = await Promise.all([
            this.find(filter, { ...options, skip, limit }),
            this.count(filter),
        ]);

        return {
            docs,
            total,
            page,
            limit,
            totalPages: Math.ceil(total / limit),
            hasNextPage: page * limit < total,
            hasPrevPage: page > 1,
        };
    }

    async aggregate(pipeline) {
        return this.model.aggregate(pipeline);
    }

    async bulkWrite(operations) {
        return this.model.bulkWrite(operations);
    }
}

module.exports = BaseRepository;
