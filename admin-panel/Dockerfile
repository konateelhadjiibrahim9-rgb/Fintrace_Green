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

# The Firebase web configuration is the public application configuration used
# by src/lib/firebase.js. It is not injected as Docker ENV/ARG values, so it is
# not mistaken for a container secret or persisted in the final nginx image.
ARG VITE_API_URL

# Build the application
RUN VITE_API_URL="${VITE_API_URL}" npm run build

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
