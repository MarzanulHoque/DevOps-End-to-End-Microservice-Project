# syntax=docker/dockerfile:1

# ---------- Stage 1: build the virtualenv ----------
FROM python:3.12-slim-bookworm AS builder

ENV PIP_DISABLE_PIP_VERSION_CHECK=1

# Isolated venv so the runtime stage copies one self-contained directory
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# Dependencies first so code changes don't reinstall them
COPY requirements.txt ./
RUN --mount=type=cache,target=/root/.cache/pip \
    pip install -r requirements.txt \
 && opentelemetry-bootstrap -a install

# ---------- Stage 2: runtime ----------
FROM python:3.12-slim-bookworm AS release

# Run as an unprivileged user
RUN groupadd --system app && useradd --system --gid app --no-create-home app

# No .pyc files in the image, logs flushed straight to stdout
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH"

COPY --from=builder /opt/venv /opt/venv

WORKDIR /usr/src/app/

COPY --chown=app:app *.py ./

USER app

ENV RECOMMENDATION_PORT=1010
EXPOSE 1010

ENTRYPOINT ["python", "recommendation_server.py"]
