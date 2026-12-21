# syntax=docker/dockerfile:1

# ---------- Stage 1: build ----------
FROM eclipse-temurin:21-jdk-noble AS builder

WORKDIR /usr/src/app/

# Gradle wrapper and build scripts first so the wrapper download is cached as its own layer
COPY gradlew settings.gradle build.gradle ./
COPY gradle ./gradle
RUN chmod +x ./gradlew

COPY . .

# Gradle caches live in a BuildKit cache mount, not in the image
RUN --mount=type=cache,target=/root/.gradle,sharing=locked \
    ./gradlew installDist -PprotoSourceDir=./pb --no-daemon

# ---------- Stage 2: runtime ----------
# glibc-based JRE (not Alpine): netty-tcnative ships glibc native libraries
FROM eclipse-temurin:21-jre-noble AS release

# Run as an unprivileged user
RUN groupadd --system app && useradd --system --gid app --no-create-home app

WORKDIR /usr/src/app/

# Ship only the packaged app (start script + jars), not sources or Gradle files
COPY --from=builder --chown=app:app /usr/src/app/build/install/opentelemetry-demo-ad/ ./

USER app

ENV AD_PORT=9099
# Size the heap from the container memory limit
ENV JAVA_OPTS="-XX:MaxRAMPercentage=75.0"
EXPOSE 9099

ENTRYPOINT ["./bin/Ad"]
