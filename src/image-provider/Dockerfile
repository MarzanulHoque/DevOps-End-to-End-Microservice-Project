# syntax=docker/dockerfile:1
# Build context: this folder  ->  docker build -t image-provider src/image-provider

# The -otel variant already ships the OpenTelemetry nginx module
FROM nginx:1.28.0-otel

COPY --chown=root:root static /static
COPY nginx.conf.template /etc/nginx/nginx.conf.template

# Unprivileged nginx user from the base image (port > 1024, pid/temp files in /tmp)
USER nginx

ENV IMAGE_PROVIDER_PORT=8081
EXPOSE 8081

STOPSIGNAL SIGQUIT

# Render the config into /tmp (read-only root fs friendly); exec makes nginx PID 1
ENTRYPOINT ["/bin/sh", "-c", "envsubst '$OTEL_COLLECTOR_HOST $IMAGE_PROVIDER_PORT $OTEL_COLLECTOR_PORT_GRPC $OTEL_SERVICE_NAME' < /etc/nginx/nginx.conf.template > /tmp/nginx.conf && exec nginx -c /tmp/nginx.conf -g 'daemon off;'"]
