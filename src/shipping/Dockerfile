# syntax=docker/dockerfile:1
# Build from the repo root (needs pb/): docker build -f src/shipping/Dockerfile .

# ---------- Stage 1: build ----------
FROM rust:1.91-slim-bookworm AS builder

# protoc is needed by tonic-build to compile demo.proto
RUN apt-get update \
 && apt-get install -y --no-install-recommends protobuf-compiler \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app/

COPY src/shipping/ ./
COPY pb/ ./proto/

# Registry and target dir live in cache mounts (fast rebuilds, not stored in the image),
# so the binary is copied out of target/ in the same RUN
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/app/target \
    cargo build --release --locked --features="dockerproto" \
 && cp target/release/shipping /usr/local/bin/shipping

# ---------- Stage 2: runtime ----------
FROM debian:bookworm-slim AS release

# Run as an unprivileged user
RUN groupadd --system app && useradd --system --gid app --no-create-home app

WORKDIR /app/

COPY --from=builder --chown=app:app /usr/local/bin/shipping ./shipping

USER app

ENV SHIPPING_PORT=50050
EXPOSE 50050

ENTRYPOINT ["./shipping"]
