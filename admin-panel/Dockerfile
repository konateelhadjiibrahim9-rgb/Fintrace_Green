# Build stage
FROM node:20-alpine AS builder

WORKDIR /app

# Standard optional proxy build arguments. They are intentionally value-free:
# local/CI environments may provide them when container egress requires one.
ARG HTTP_PROXY
ARG HTTPS_PROXY
ARG NO_PROXY

# Copy package files
COPY package*.json ./

# Install dependencies
RUN HTTP_PROXY="${HTTP_PROXY}" HTTPS_PROXY="${HTTPS_PROXY}" NO_PROXY="${NO_PROXY}" npm ci --no-audit --no-fund \
    && test -x node_modules/.bin/vite

# Copy source code
COPY . .

# The Firebase web configuration is public application configuration. Inject it
# only for the build; it is not persisted as ENV in the final nginx image.
ARG VITE_FIREBASE_API_KEY
ARG VITE_FIREBASE_AUTH_DOMAIN
ARG VITE_FIREBASE_PROJECT_ID
ARG VITE_FIREBASE_STORAGE_BUCKET
ARG VITE_FIREBASE_MESSAGING_SENDER_ID
ARG VITE_FIREBASE_APP_ID
ARG VITE_FIREBASE_MEASUREMENT_ID
ARG VITE_API_URL
ARG VITE_FINTRACE_ENV=production

# Vite reads only variables present in the build process. These values are
# public Firebase Web configuration (not Admin credentials); keep secrets out
# of this image and provide them through build arguments or an ignored local
# staging environment file.
ENV VITE_FIREBASE_API_KEY=${VITE_FIREBASE_API_KEY} \
    VITE_FIREBASE_AUTH_DOMAIN=${VITE_FIREBASE_AUTH_DOMAIN} \
    VITE_FIREBASE_PROJECT_ID=${VITE_FIREBASE_PROJECT_ID} \
    VITE_FIREBASE_STORAGE_BUCKET=${VITE_FIREBASE_STORAGE_BUCKET} \
    VITE_FIREBASE_MESSAGING_SENDER_ID=${VITE_FIREBASE_MESSAGING_SENDER_ID} \
    VITE_FIREBASE_APP_ID=${VITE_FIREBASE_APP_ID} \
    VITE_FIREBASE_MEASUREMENT_ID=${VITE_FIREBASE_MEASUREMENT_ID} \
    VITE_API_URL=${VITE_API_URL} \
    VITE_FINTRACE_ENV=${VITE_FINTRACE_ENV}

# Build the application. Build args are available to Vite as VITE_* variables;
# do not interpolate them into the Docker instruction because BuildKit would
# otherwise reproduce their values in its logs.
RUN node -e "const keys = ['VITE_FIREBASE_API_KEY', 'VITE_FIREBASE_AUTH_DOMAIN', 'VITE_FIREBASE_PROJECT_ID', 'VITE_FIREBASE_STORAGE_BUCKET', 'VITE_FIREBASE_MESSAGING_SENDER_ID', 'VITE_FIREBASE_APP_ID']; const expected = { production: 'fintrace-green-pro', staging: 'fintrace-green-staging' }; const mode = process.env.VITE_FINTRACE_ENV || 'production'; const missing = keys.filter((key) => !process.env[key]); if (missing.length || !expected[mode] || process.env.VITE_FIREBASE_PROJECT_ID !== expected[mode]) { console.error('Invalid FinTrace Firebase build configuration.'); process.exit(1); }" \
    && npm run build -- --mode "${VITE_FINTRACE_ENV}"

# Production stage
FROM nginx:alpine

# Install wget for health check
RUN apk add --no-cache wget

# Copy built assets from builder
COPY --from=builder /app/dist /usr/share/nginx/html

# Copy nginx configuration
COPY nginx-admin.conf /etc/nginx/conf.d/default.conf

# Expose port
EXPOSE 80

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost/ || exit 1

# Start nginx
CMD ["nginx", "-g", "daemon off;"]
