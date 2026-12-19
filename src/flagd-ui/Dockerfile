# syntax=docker/dockerfile:1
# Build context: this folder  ->  docker build -t flagd-ui src/flagd-ui

# ---------- Stage 1: dependencies + build ----------
FROM node:24-alpine3.22 AS builder

WORKDIR /app

ENV NEXT_TELEMETRY_DISABLED=1

COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm \
    npm ci

COPY . .
RUN npm run build

# ---------- Stage 2: runtime ----------
FROM node:24-alpine3.22 AS release

WORKDIR /app

ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1

# Run as an unprivileged user
RUN addgroup -S -g 1001 nodejs && adduser -S -u 1001 -G nodejs nextjs

# Standalone server (server.js + only the traced deps) and static assets
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

# Flag definitions are read/written here; mount the flagd config at /app/data
RUN mkdir -p /app/data && chown nextjs:nodejs /app/data

USER nextjs

ENV PORT=4000 \
    HOSTNAME=0.0.0.0
EXPOSE 4000

# Run node directly (not npm) so SIGTERM reaches the app
ENTRYPOINT ["node", "server.js"]
