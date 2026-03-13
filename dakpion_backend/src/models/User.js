'use strict';

const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const userSchema = new mongoose.Schema(
    {
        username: {
            type: String,
            required: true,
            unique: true,
            trim: true,
            minlength: 3,
            maxlength: 30,
            index: true,
        },
        display_name: {
            type: String,
            required: true,
            trim: true,
            maxlength: 50,
        },
        email: {
            type: String,
            required: true,
            unique: true,
            lowercase: true,
            trim: true,
            index: true,
        },
        phone: {
            type: String,
            sparse: true,
            trim: true,
            index: true,
        },
        password: {
            type: String,
            required: true,
            minlength: 8,
            select: false,
        },
        profile_picture: {
            type: String,
            default: null,
        },
        bio: {
            type: String,
            maxlength: 500,
            default: '',
        },
        status: {
            type: String,
            enum: ['active', 'inactive', 'suspended', 'deleted'],
            default: 'active',
            index: true,
        },
        last_seen: {
            type: Date,
            default: Date.now,
        },
        is_verified: {
            type: Boolean,
            default: false,
        },
        verification_code: {
            type: String,
            select: false,
        },
        verification_code_expires: {
            type: Date,
            select: false,
        },
        password_reset_token: {
            type: String,
            select: false,
        },
        password_reset_expires: {
            type: Date,
            select: false,
        },
        failed_login_attempts: {
            type: Number,
            default: 0,
            select: false,
        },
        account_locked_until: {
            type: Date,
            default: null,
            select: false,
        },
        refresh_tokens: [
            {
                token: { type: String, required: true },
                device_info: { type: String },
                created_at: { type: Date, default: Date.now },
                expires_at: { type: Date, required: true },
            },
        ],
        devices: [
            {
                device_id: { type: String, required: true },
                device_type: { type: String, enum: ['web', 'ios', 'android', 'desktop'] },
                push_token: { type: String },
                last_active: { type: Date, default: Date.now },
            },
        ],
        settings: {
            notifications_enabled: { type: Boolean, default: true },
            read_receipts: { type: Boolean, default: true },
            last_seen_visible: { type: Boolean, default: true },
            two_factor_enabled: { type: Boolean, default: false },
        },
    },
    {
        timestamps: { createdAt: 'created_at', updatedAt: 'updated_at' },
        toJSON: { virtuals: true },
        toObject: { virtuals: true },
    },
);

// Indexes for query performance
userSchema.index({ username: 'text', display_name: 'text' });
userSchema.index({ created_at: -1 });
userSchema.index({ 'refresh_tokens.token': 1 });

// Hash password before saving
userSchema.pre('save', async function (next) {
    if (!this.isModified('password')) return next();
    this.password = await bcrypt.hash(this.password, 12);
    next();
});

// Compare password
userSchema.methods.comparePassword = async function (candidatePassword) {
    return bcrypt.compare(candidatePassword, this.password);
};

// Check if account is locked
userSchema.methods.isLocked = function () {
    return this.account_locked_until && this.account_locked_until > new Date();
};

// Clean expired refresh tokens
userSchema.methods.cleanExpiredTokens = function () {
    this.refresh_tokens = this.refresh_tokens.filter(
        (t) => t.expires_at > new Date(),
    );
};

const User = mongoose.model('User', userSchema);

module.exports = User;
