FROM node:20-alpine AS base

WORKDIR /app

# Install dumb-init for proper signal handling
RUN apk add --no-cache dumb-init

# Copy package files
COPY package*.json ./

# Production dependencies only
FROM base AS production-deps
RUN npm ci --only=production --ignore-scripts

# All dependencies (for building/testing)
FROM base AS all-deps
RUN npm ci --ignore-scripts

# Production image
FROM base AS production

ENV NODE_ENV=production

# Copy production dependencies
COPY --from=production-deps /app/node_modules ./node_modules

# Copy source code
COPY src/ ./src/
COPY package.json ./

# Create logs directory
RUN mkdir -p logs && chown -R node:node /app

# Use non-root user
USER node

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:3000/health || exit 1

# Use dumb-init as PID 1
ENTRYPOINT ["dumb-init", "--"]

CMD ["node", "src/server.js"]
