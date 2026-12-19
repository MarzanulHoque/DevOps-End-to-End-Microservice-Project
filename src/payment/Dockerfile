# syntax=docker/dockerfile:1
# Build context: repo root  ->  docker build -f src/payment/Dockerfile .

# ---------- Stage 1: install production dependencies ----------
FROM node:24-alpine3.22 AS deps

WORKDIR /usr/src/app/

# Toolchain only in this stage, for any native addons
RUN apk add --no-cache python3 make g++

COPY src/payment/package.json src/payment/package-lock.json ./
RUN --mount=type=cache,target=/root/.npm \
    npm ci --omit=dev

# ---------- Stage 2: runtime ----------
FROM node:24-alpine3.22 AS release

WORKDIR /usr/src/app/

ENV NODE_ENV=production

# Built-in unprivileged "node" user from the official image
COPY --from=deps --chown=node:node /usr/src/app/node_modules/ ./node_modules/
COPY --chown=node:node src/payment/*.js src/payment/package.json ./
COPY --chown=node:node pb/demo.proto ./

USER node

ENV PAYMENT_PORT=50051
EXPOSE 50051

# Run node directly (not npm) so SIGTERM reaches the app
ENTRYPOINT ["node", "--require", "./opentelemetry.js", "index.js"]
