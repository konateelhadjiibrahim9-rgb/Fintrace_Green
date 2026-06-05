# Admin Panel Dockerfile for FinTrace Green
FROM node:18-alpine

# Set working directory
WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci

# Copy source code
COPY . .

# Build the application
RUN npm run build

# Expose port
EXPOSE 5174

# Start application in preview mode with host binding
CMD ["npm", "run", "preview", "--", "--host", "0.0.0.0", "--port", "5174"]
