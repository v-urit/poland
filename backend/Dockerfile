FROM golang:1.22-alpine AS builder
WORKDIR /app
RUN apk add --no-cache git ca-certificates
COPY go.mod ./
COPY cmd ./cmd
COPY db ./db
COPY internal ./internal
COPY sqlc.yaml ./
RUN go mod tidy && CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o poland-server ./cmd/server

FROM alpine:3.20
RUN apk --no-cache add ca-certificates tzdata
WORKDIR /app
COPY --from=builder /app/poland-server .
RUN mkdir -p /app/data
ENV PORT=8080
ENV DATA_DIR=/app/data
EXPOSE 8080
VOLUME ["/app/data"]
CMD ["./poland-server"]
