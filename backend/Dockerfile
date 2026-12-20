FROM golang:1.27-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /bitplus ./cmd/server

FROM alpine:3.23
RUN apk add --no-cache ca-certificates tzdata && adduser -D -H bitplus
COPY --from=build /bitplus /usr/local/bin/bitplus
USER bitplus
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=20s \
  CMD wget -qO /dev/null http://127.0.0.1:8080/api/v1/health || exit 1
CMD ["bitplus"]
