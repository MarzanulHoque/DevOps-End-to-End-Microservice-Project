# syntax=docker/dockerfile:1
# Build from the repo root (needs pb/demo.proto):
#   docker build -f src/currency/Dockerfile -t currency .

# ---------- Stage 1: build ----------
FROM alpine:3.22 AS builder

RUN apk add --no-cache git cmake make g++ grpc-dev protobuf-dev linux-headers

# OpenTelemetry C++ SDK (mostly static; its proto libs are shared, copied below).
# Separate layer: only rebuilt when the version changes.
# 1.21.0 is the last release with trace/semantic_conventions.h, which server.cpp includes
ARG OPENTELEMETRY_CPP_VERSION=1.21.0
RUN git clone --depth 1 --branch v${OPENTELEMETRY_CPP_VERSION} \
        https://github.com/open-telemetry/opentelemetry-cpp /tmp/opentelemetry-cpp \
 && cmake -S /tmp/opentelemetry-cpp -B /tmp/opentelemetry-cpp/build \
        -DCMAKE_CXX_STANDARD=17 -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
        -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
        -DWITH_EXAMPLES=OFF -DWITH_OTLP_GRPC=ON -DWITH_ABSEIL=ON \
 && cmake --build /tmp/opentelemetry-cpp/build -j"$(nproc)" --target install \
 && rm -rf /tmp/opentelemetry-cpp

COPY src/currency /currency
COPY pb/demo.proto /currency/proto/demo.proto

# - Prefer CMake config packages: avoids a protobuf target clash between
#   FindProtobuf (module mode) and gRPC's config package on newer Alpine.
# - CMP0057=NEW: the project declares CMake 3.1 policies, but the
#   OpenTelemetry config uses if(IN_LIST), which needs this policy.
RUN cmake -S /currency -B /currency/build -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_POLICY_DEFAULT_CMP0057=NEW \
        -DCMAKE_FIND_PACKAGE_PREFER_CONFIG=ON -Dprotobuf_MODULE_COMPATIBLE=ON \
        -DProtobuf_PROTOC_EXECUTABLE=/usr/bin/protoc -DPROTOBUF_PROTOC_EXECUTABLE=/usr/bin/protoc \
 && cmake --build /currency/build -j"$(nproc)" \
 && strip /currency/build/currency

# ---------- Stage 2: runtime ----------
FROM alpine:3.22 AS release

# Shared runtime libraries only (no headers, compilers or protoc)
RUN apk add --no-cache grpc-cpp libprotobuf \
 && addgroup -S app && adduser -S -G app app

# otel-cpp builds its generated proto code as shared libs; everything else is
# static or provided by the apk packages above
COPY --from=builder /usr/local/lib/libopentelemetry_proto.so \
                    /usr/local/lib/libopentelemetry_proto_grpc.so /usr/local/lib/
COPY --from=builder /currency/build/currency /usr/local/bin/currency

USER app

ENV CURRENCY_PORT=7001
EXPOSE 7001

# The binary takes the port as an argument; `exec` replaces the shell so the
# binary runs as PID 1 and receives SIGTERM directly.
ENTRYPOINT ["/bin/sh", "-c", "exec /usr/local/bin/currency \"$CURRENCY_PORT\""]
