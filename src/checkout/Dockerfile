# syntax=docker/dockerfile:1

# ---------- Stage 1: build ----------
FROM golang:1.25-alpine3.22 AS builder

WORKDIR /usr/src/app/

# Copy module files first so dependency download is cached as its own layer
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

COPY . .

# Static, stripped binary with no local paths baked in
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o checkout .

# ---------- Stage 2: runtime ----------
FROM alpine:3.22 AS release

# Run as an unprivileged user
RUN addgroup -S app && adduser -S -G app app

WORKDIR /usr/src/app/

COPY --from=builder --chown=app:app /usr/src/app/checkout ./

USER app

ENV CHECKOUT_PORT=5050
EXPOSE 5050

ENTRYPOINT ["./checkout"]
