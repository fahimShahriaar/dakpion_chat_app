'use strict';

const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const config = require('../config');
const userRepository = require('../repositories/UserRepository');
const { UnauthorizedError, BadRequestError, ConflictError } = require('../utils/errors');
const { generateVerificationCode, sanitizeUser } = require('../utils/helpers');
const logger = require('../utils/logger');

class AuthService {
    async register({ username, display_name, email, phone, password }) {
        // Check existing user
        const [existingEmail, existingUsername] = await Promise.all([
            userRepository.findByEmail(email),
            userRepository.findByUsername(username),
        ]);

        if (existingEmail) throw new ConflictError('Email already registered');
        if (existingUsername) throw new ConflictError('Username already taken');

        const verificationCode = generateVerificationCode();
        const user = await userRepository.create({
            username,
            display_name: display_name || username,
            email,
            phone,
            password,
            verification_code: verificationCode,
            verification_code_expires: new Date(Date.now() + 10 * 60 * 1000), // 10 min
        });

        // TODO: Send verification email via notification queue

        const tokens = await this._generateTokenPair(user._id);
        await this._storeRefreshToken(user._id, tokens.refreshToken);

        return {
            user: sanitizeUser(user),
            ...tokens,
        };
    }

    async login({ email, password, device_info }) {
        const user = await userRepository.findByEmail(email);
        if (!user) throw new UnauthorizedError('Invalid credentials');

        if (user.isLocked()) {
            const minutesLeft = Math.ceil((user.account_locked_until - Date.now()) / 60000);
            throw new UnauthorizedError(`Account locked. Try again in ${minutesLeft} minutes`);
        }

        if (user.status === 'suspended') throw new UnauthorizedError('Account suspended');
        if (user.status === 'deleted') throw new UnauthorizedError('Account not found');

        const isPasswordValid = await user.comparePassword(password);
        if (!isPasswordValid) {
            await userRepository.incrementFailedLogins(user._id);
            throw new UnauthorizedError('Invalid credentials');
        }

        await userRepository.resetFailedLogins(user._id);

        const tokens = await this._generateTokenPair(user._id);
        await this._storeRefreshToken(user._id, tokens.refreshToken, device_info);

        return {
            user: sanitizeUser(user),
            ...tokens,
        };
    }

    async refreshToken(refreshToken) {
        let decoded;
        try {
            decoded = jwt.verify(refreshToken, config.jwt.refreshSecret);
        } catch {
            throw new UnauthorizedError('Invalid refresh token');
        }

        const user = await userRepository.findById(decoded.userId);
        if (!user) throw new UnauthorizedError('User not found');

        // Verify refresh token exists in user's stored tokens
        const storedToken = user.refresh_tokens.find((t) => t.token === refreshToken);
        if (!storedToken) throw new UnauthorizedError('Refresh token revoked');
        if (storedToken.expires_at < new Date()) {
            await userRepository.removeRefreshToken(user._id, refreshToken);
            throw new UnauthorizedError('Refresh token expired');
        }

        // Rotate refresh token
        await userRepository.removeRefreshToken(user._id, refreshToken);
        const tokens = await this._generateTokenPair(user._id);
        await this._storeRefreshToken(user._id, tokens.refreshToken);

        return tokens;
    }

    async logout(userId, refreshToken) {
        await userRepository.removeRefreshToken(userId, refreshToken);
    }

    async logoutAll(userId) {
        await userRepository.removeAllRefreshTokens(userId);
    }

    async verifyEmail(userId, code) {
        const user = await userRepository.findOne(
            { _id: userId },
            '+verification_code +verification_code_expires',
        );

        if (!user) throw new BadRequestError('User not found');
        if (user.is_verified) throw new BadRequestError('Email already verified');
        if (!user.verification_code || user.verification_code !== code) {
            throw new BadRequestError('Invalid verification code');
        }
        if (user.verification_code_expires < new Date()) {
            throw new BadRequestError('Verification code expired');
        }

        return userRepository.updateById(userId, {
            is_verified: true,
            verification_code: null,
            verification_code_expires: null,
        });
    }

    async requestPasswordReset(email) {
        const user = await userRepository.findByEmail(email);
        if (!user) return; // Don't reveal if email exists

        const resetToken = crypto.randomBytes(32).toString('hex');
        const hashedToken = crypto.createHash('sha256').update(resetToken).digest('hex');

        await userRepository.updateById(user._id, {
            password_reset_token: hashedToken,
            password_reset_expires: new Date(Date.now() + 60 * 60 * 1000), // 1 hour
        });

        // TODO: Send password reset email via notification queue
        return resetToken;
    }

    async resetPassword(token, newPassword) {
        const hashedToken = crypto.createHash('sha256').update(token).digest('hex');

        const user = await userRepository.findOne({
            password_reset_token: hashedToken,
            password_reset_expires: { $gt: new Date() },
        });

        if (!user) throw new BadRequestError('Invalid or expired reset token');

        user.password = newPassword;
        user.password_reset_token = undefined;
        user.password_reset_expires = undefined;
        user.refresh_tokens = []; // Invalidate all sessions
        await user.save();

        return sanitizeUser(user);
    }

    async verifyToken(token) {
        try {
            return jwt.verify(token, config.jwt.secret);
        } catch {
            throw new UnauthorizedError('Invalid or expired token');
        }
    }

    async _generateTokenPair(userId) {
        const accessToken = jwt.sign(
            { userId, type: 'access' },
            config.jwt.secret,
            {
                expiresIn: config.jwt.expiresIn,
                issuer: config.jwt.issuer,
                audience: config.jwt.audience,
            },
        );

        const refreshToken = jwt.sign(
            { userId, type: 'refresh' },
            config.jwt.refreshSecret,
            {
                expiresIn: config.jwt.refreshExpiresIn,
                issuer: config.jwt.issuer,
            },
        );

        return { accessToken, refreshToken };
    }

    async _storeRefreshToken(userId, refreshToken, device_info) {
        const decoded = jwt.decode(refreshToken);
        await userRepository.addRefreshToken(userId, {
            token: refreshToken,
            device_info: device_info || 'unknown',
            expires_at: new Date(decoded.exp * 1000),
        });
    }
}

module.exports = new AuthService();
