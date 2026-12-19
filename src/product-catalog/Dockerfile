# ---------- Stage 1: build ----------
FROM golang:1.22-alpine AS builder

WORKDIR /usr/src/app/

# Copy module files first so dependency download is cached as its own layer
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

COPY . .

RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go build -o product-catalog .

# ---------- Stage 2: runtime ----------
FROM alpine AS release

WORKDIR /usr/src/app/

COPY ./products/ ./products/
COPY --from=builder /usr/src/app/product-catalog ./

ENV PRODUCT_CATALOG_PORT=8088
EXPOSE 8088

ENTRYPOINT ["./product-catalog"]
