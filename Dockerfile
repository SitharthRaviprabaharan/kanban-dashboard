# Stage 1: Build the React application
FROM node:22-alpine AS builder

WORKDIR /app

COPY package*.json ./

RUN npm ci

COPY . .

RUN npm run build


# Stage 2: Serve the production build
FROM nginx:alpine AS runtime

# Replace the default Nginx configuration
COPY nginx.conf /etc/nginx/nginx.conf

# Copy only the production build from the builder stage
COPY --from=builder /app/dist /usr/share/nginx/html

# Run Nginx as a non-root user
USER nginx

# Document the application port
EXPOSE 8080

# Check whether Nginx is responding
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q --spider http://127.0.0.1:8080/ || exit 1