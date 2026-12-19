# syntax=docker/dockerfile:1

# ---------- Stage 1: install gems ----------
FROM ruby:3.3-slim-bookworm AS builder

# Compilers only in the build stage (native gems: puma, nio4r)
RUN apt-get update \
 && apt-get install -y --no-install-recommends build-essential \
 && rm -rf /var/lib/apt/lists/*

# Frozen lockfile, production gems only
ENV BUNDLE_DEPLOYMENT=1 \
    BUNDLE_FROZEN=1 \
    BUNDLE_WITHOUT="development:test"

WORKDIR /email_server

# Dependencies first so code changes don't reinstall gems
COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4 \
 && rm -rf vendor/bundle/ruby/*/cache

# ---------- Stage 2: runtime ----------
FROM ruby:3.3-slim-bookworm AS release

# Run as an unprivileged user
RUN groupadd --system app && useradd --system --gid app --no-create-home app

ENV BUNDLE_DEPLOYMENT=1 \
    BUNDLE_FROZEN=1 \
    BUNDLE_WITHOUT="development:test" \
    RACK_ENV=production

WORKDIR /email_server

# Gems were installed into ./vendor/bundle (deployment mode); code and gems stay root-owned (read-only)
COPY --from=builder /email_server/vendor /email_server/vendor
COPY Gemfile Gemfile.lock email_server.rb ./
COPY views ./views

USER app

ENV EMAIL_PORT=6060
EXPOSE 6060

ENTRYPOINT ["bundle", "exec", "ruby", "email_server.rb"]
