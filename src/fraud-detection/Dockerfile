# syntax=docker/dockerfile:1
# Build from the repo root (needs pb/):
#   docker build -f src/fraud-detection/Dockerfile -t fraud-detection:v1 .

# ---------- Stage 1: build ----------
# JDK 17 matches kotlinOptions.jvmTarget and the Gradle 8.4 wrapper
FROM eclipse-temurin:17-jdk-noble AS builder

WORKDIR /usr/src/app/

# Project's own Gradle wrapper (pinned version) instead of a floating gradle image
COPY src/fraud-detection/gradlew src/fraud-detection/settings.gradle.kts src/fraud-detection/build.gradle.kts src/fraud-detection/gradle.properties ./
COPY src/fraud-detection/gradle ./gradle
RUN chmod +x ./gradlew

COPY src/fraud-detection/src ./src
COPY pb/demo.proto ./src/main/proto/

# Gradle caches live in a BuildKit cache mount, not in the image
RUN --mount=type=cache,target=/root/.gradle,sharing=locked \
    ./gradlew shadowJar --no-daemon

# ---------- Stage 2: runtime ----------
# glibc-based JRE (not Alpine): netty native libraries need glibc
FROM eclipse-temurin:17-jre-noble AS release

# Run as an unprivileged user
RUN groupadd --system app && useradd --system --gid app --no-create-home app

WORKDIR /usr/src/app/

# Ship only the fat jar
COPY --from=builder --chown=app:app /usr/src/app/build/libs/fraud-detection-1.0-all.jar ./

USER app

# Size the heap from the container memory limit
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0"

ENTRYPOINT ["java", "-jar", "fraud-detection-1.0-all.jar"]
