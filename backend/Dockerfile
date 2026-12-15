# syntax=docker/dockerfile:1

FROM golang:1.22-alpine AS builder
WORKDIR /app

ARG GOPROXY=https://proxy.golang.org,direct
ENV GOPROXY=${GOPROXY}

RUN apk add --no-cache git ca-certificates

COPY go.mod ./
COPY cmd ./cmd
COPY db ./db
COPY internal ./internal
COPY sqlc.yaml ./

RUN go mod tidy && \
    CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o poland-server ./cmd/server

FROM alpine:3.20
RUN apk --no-cache add ca-certificates tzdata && \
    addgroup -g 10001 -S appgroup && \
    adduser -u 10001 -S appuser -G appgroup

WORKDIR /app
COPY --from=builder --chown=appuser:appgroup /app/poland-server ./poland-server
RUN mkdir -p /app/data /app/assets/audio && \
    chown -R appuser:appgroup /app

USER appuser

ENV PORT=8080
ENV DATA_DIR=/app/data
EXPOSE 8080
VOLUME ["/app/data"]

CMD ["./poland-server"]
