# Grafana with the OpenSearch plugin and provisioning baked in,
# so the container needs no host mounts and no internet at startup.
FROM grafana/grafana:12.2.0

ARG OPENSEARCH_PLUGIN_VERSION=2.34.9
RUN grafana cli plugins install grafana-opensearch-datasource ${OPENSEARCH_PLUGIN_VERSION}

COPY grafana.ini /etc/grafana/grafana.ini
COPY provisioning/ /etc/grafana/provisioning/

# Base image already runs as the non-root grafana user (uid 472)
EXPOSE 3000
