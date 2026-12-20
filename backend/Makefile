.PHONY: run build test db

run:      ## start the API on :8080
	go run ./cmd/server

build:    ## compile a single binary into bin/
	go build -o bin/bitplus ./cmd/server

test:
	go test ./...

db:       ## start only PostgreSQL in Docker
	docker compose up -d db
