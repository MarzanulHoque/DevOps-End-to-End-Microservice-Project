# syntax=docker/dockerfile:1
# Build context: this folder  ->  docker build -t frontend-proxy src/frontend-proxy

FROM envoyproxy/envoy:v1.35.3

# envsubst renders the config template from environment variables at startup
RUN apt-get update \
 && apt-get install -y --no-install-recommends gettext-base \
 && rm -rf /var/lib/apt/lists/*

COPY envoy.tmpl.yaml /etc/envoy/envoy.tmpl.yaml

# Built-in unprivileged user of the Envoy image
USER envoy

EXPOSE 8080

# Render to /tmp (works with a read-only root filesystem); exec makes envoy PID 1
ENTRYPOINT ["/bin/sh", "-c", "envsubst < /etc/envoy/envoy.tmpl.yaml > /tmp/envoy.yaml && exec envoy -c /tmp/envoy.yaml"]
