# Build stage
FROM node:20-alpine AS builder

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci --no-audit --no-fund \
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

# Build the application
RUN test -n "${VITE_FIREBASE_API_KEY}" \
    && test -n "${VITE_FIREBASE_AUTH_DOMAIN}" \
    && test -n "${VITE_FIREBASE_PROJECT_ID}" \
    && test -n "${VITE_FIREBASE_STORAGE_BUCKET}" \
    && test -n "${VITE_FIREBASE_MESSAGING_SENDER_ID}" \
    && test -n "${VITE_FIREBASE_APP_ID}" \
    && VITE_FIREBASE_API_KEY="${VITE_FIREBASE_API_KEY}" \
       VITE_FIREBASE_AUTH_DOMAIN="${VITE_FIREBASE_AUTH_DOMAIN}" \
       VITE_FIREBASE_PROJECT_ID="${VITE_FIREBASE_PROJECT_ID}" \
       VITE_FIREBASE_STORAGE_BUCKET="${VITE_FIREBASE_STORAGE_BUCKET}" \
       VITE_FIREBASE_MESSAGING_SENDER_ID="${VITE_FIREBASE_MESSAGING_SENDER_ID}" \
       VITE_FIREBASE_APP_ID="${VITE_FIREBASE_APP_ID}" \
       VITE_FIREBASE_MEASUREMENT_ID="${VITE_FIREBASE_MEASUREMENT_ID}" \
       VITE_API_URL="${VITE_API_URL}" npm run build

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
