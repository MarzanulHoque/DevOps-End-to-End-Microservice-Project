# syntax=docker/dockerfile:1
# Build from the repo root (needs pb/demo.proto):
#   docker build -f src/accounting/Dockerfile -t accounting:v1 .

# ---------- Stage 1: build ----------
FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:8.0-bookworm-slim AS builder
ARG TARGETARCH

WORKDIR /src/Accounting

# Project file + proto first so restore is cached until dependencies change
COPY src/accounting/Accounting.csproj ./
COPY pb/demo.proto ./proto/
# Docker arch names (amd64) -> .NET runtime identifiers (linux-x64)
RUN echo "linux-$([ "$TARGETARCH" = "amd64" ] && echo x64 || echo "$TARGETARCH")" > /tmp/rid
RUN --mount=type=cache,target=/root/.nuget/packages,sharing=locked \
    dotnet restore ./Accounting.csproj -r "$(cat /tmp/rid)"

COPY src/accounting/ ./
RUN --mount=type=cache,target=/root/.nuget/packages,sharing=locked \
    dotnet publish ./Accounting.csproj -r "$(cat /tmp/rid)" \
      -c Release --no-restore -o /app/publish /p:UseAppHost=false

# ---------- Stage 2: runtime ----------
# ASP.NET runtime: a dependency (OpenTelemetry auto-instrumentation) needs Microsoft.AspNetCore.App
FROM mcr.microsoft.com/dotnet/aspnet:8.0-bookworm-slim AS release

WORKDIR /app

# Log directory for the OpenTelemetry .NET auto-instrumentation, owned by the built-in non-root user
RUN mkdir -p /var/log/opentelemetry/dotnet && chown $APP_UID /var/log/opentelemetry/dotnet

COPY --from=builder --chown=$APP_UID /app/publish ./

USER $APP_UID

# instrument.sh comes from the OpenTelemetry.AutoInstrumentation NuGet package
ENTRYPOINT ["./instrument.sh", "dotnet", "Accounting.dll"]
