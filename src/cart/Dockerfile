# syntax=docker/dockerfile:1
# Build from the repo root (needs pb/demo.proto):
#   docker build -f src/cart/Dockerfile -t cart:v1 .

# ---------- Stage 1: build ----------
FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:8.0-bookworm-slim AS builder
ARG TARGETARCH

WORKDIR /usr/src/app

# Project files + protos first so restore is cached until dependencies change
COPY src/cart/NuGet.config ./
COPY src/cart/src/cart.csproj ./src/
COPY pb/ ./pb/
# Docker arch names (amd64) -> .NET runtime identifiers (linux-musl-x64)
RUN echo "linux-musl-$([ "$TARGETARCH" = "amd64" ] && echo x64 || echo "$TARGETARCH")" > /tmp/rid
RUN --mount=type=cache,target=/root/.nuget/packages,sharing=locked \
    dotnet restore ./src/cart.csproj -r "$(cat /tmp/rid)"

COPY src/cart/src/ ./src/
# Self-contained single-file binary (settings in cart.csproj): no .NET runtime needed in the final image
RUN --mount=type=cache,target=/root/.nuget/packages,sharing=locked \
    dotnet publish ./src/cart.csproj -r "$(cat /tmp/rid)" \
      -c Release --no-restore -o /cart

# ---------- Stage 2: runtime ----------
# runtime-deps = only the native libraries a self-contained .NET app needs
FROM mcr.microsoft.com/dotnet/runtime-deps:8.0-alpine3.22 AS release

WORKDIR /usr/src/app

COPY --from=builder --chown=$APP_UID /cart/ ./

USER $APP_UID

ENV DOTNET_HOSTBUILDER__RELOADCONFIGONCHANGE=false \
    ASPNETCORE_HTTP_PORTS=7070
EXPOSE 7070

ENTRYPOINT ["./cart"]
