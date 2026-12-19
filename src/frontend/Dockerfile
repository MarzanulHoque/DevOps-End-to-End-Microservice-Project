# syntax=docker/dockerfile:1
# Build context: repo root  ->  docker build -f src/frontend/Dockerfile .

# ---------- Stage 1: all dependencies (needed to build) ----------
FROM node:24-alpine3.22 AS deps

WORKDIR /app

# Cypress is a dev-only test runner; skip its ~500MB binary download
ENV CYPRESS_INSTALL_BINARY=0

COPY src/frontend/package.json src/frontend/package-lock.json ./
RUN --mount=type=cache,target=/root/.npm \
    npm ci

# ---------- Stage 2: generate gRPC client + build Next.js ----------
FROM node:24-alpine3.22 AS builder

RUN apk add --no-cache protobuf-dev protoc

WORKDIR /app

ENV NEXT_TELEMETRY_DISABLED=1

COPY --from=deps /app/node_modules ./node_modules
COPY pb ./pb
COPY src/frontend ./

RUN npm run grpc:generate \
 && npm run build

# Instrumentation.js is preloaded with --require, outside Next's own tracing.
# Trace exactly the node_modules files it needs (nft ships inside Next)
# instead of copying the whole production node_modules.
COPY <<'EOF' /app/trace-otel.js
const { nodeFileTrace } = require('next/dist/compiled/@vercel/nft');
nodeFileTrace(['utils/telemetry/Instrumentation.js']).then(({ fileList }) => {
  console.log([...fileList].filter((f) => f.startsWith('node_modules/')).join('\n'));
});
EOF
RUN node trace-otel.js > /tmp/otel-files.txt \
 && mkdir -p /otel \
 && tar -cf - -T /tmp/otel-files.txt | tar -xf - -C /otel

# ---------- Stage 3: runtime ----------
FROM node:24-alpine3.22 AS release

WORKDIR /app

ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1

# Run as an unprivileged user
RUN addgroup -S -g 1001 nodejs && adduser -S -u 1001 -G nodejs nextjs

# OpenTelemetry packages traced for Instrumentation.js
COPY --from=builder --chown=nextjs:nodejs /otel/node_modules ./node_modules
# Standalone server (server.js + minimal traced deps), static assets, public files
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static
COPY --from=builder --chown=nextjs:nodejs /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/utils/telemetry/Instrumentation.js ./

USER nextjs

ENV PORT=8080 \
    HOSTNAME=0.0.0.0
EXPOSE 8080

# Run node directly (not npm) so SIGTERM reaches the app
ENTRYPOINT ["node", "--require", "./Instrumentation.js", "server.js"]
