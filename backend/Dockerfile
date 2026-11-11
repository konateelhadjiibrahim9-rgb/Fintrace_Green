FROM node:20-alpine

WORKDIR /app

# Standard optional proxy build arguments. They are intentionally value-free:
# local/CI environments may provide them when container egress requires one.
ARG HTTP_PROXY
ARG HTTPS_PROXY
ARG NO_PROXY

# Copy package files
COPY package*.json ./

# Install dependencies
RUN HTTP_PROXY="${HTTP_PROXY}" HTTPS_PROXY="${HTTPS_PROXY}" NO_PROXY="${NO_PROXY}" npm ci --omit=dev --no-audit --no-fund \
    && node -e "require.resolve('express'); require.resolve('firebase-admin')"

# Copy source code
COPY . .

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
  CMD node -e "require('http').get('http://localhost:3000/api/health', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})"

# Start application
CMD ["npm", "start"]
