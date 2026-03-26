# ============================================================================
# anomalyDetector — Makefile
# ============================================================================

BINARY      := anomaly-detector
CMD         := ./cmd/main.go
BUILD_DIR   := ./bin
IMAGE       := anomaly-detector
COMPOSE     := docker compose

GO          := go
GOFLAGS     := -ldflags="-s -w"

define check-env
	@test -f .env || { echo "$(YELLOW).env file not found. Run: cp .env.example .env$(RESET)"; exit 1; }
endef

# Colours
GREEN  := \033[0;32m
YELLOW := \033[0;33m
CYAN   := \033[0;36m
RESET  := \033[0m

.DEFAULT_GOAL := help

## help: print this help message
.PHONY: help
help:
	@echo ""
	@echo "$(CYAN)anomalyDetector$(RESET)"
	@echo "$(YELLOW)Usage:$(RESET) make <target>"
	@echo ""
	@sed -n 's/^## //p' $(MAKEFILE_LIST) | column -t -s ':' | sed 's/^/  /'
	@echo ""

# ----------------------------------------------------------------------------
# Go
# ----------------------------------------------------------------------------

## build: compile the binary into ./bin/
.PHONY: build
build:
	@echo "$(GREEN)Building...$(RESET)"
	@mkdir -p $(BUILD_DIR)
	$(GO) build $(GOFLAGS) -o $(BUILD_DIR)/$(BINARY) $(CMD)

## run: run the api locally (requires postgres running)
.PHONY: run
run:
	$(GO) run $(CMD)

## fmt: format all Go source files
.PHONY: fmt
fmt:
	$(GO) fmt ./...

## vet: run go vet
.PHONY: vet
vet:
	$(GO) vet ./...

## tidy: tidy and verify go modules
.PHONY: tidy
tidy:
	$(GO) mod tidy
	$(GO) mod verify

## lint: run golangci-lint (must be installed)
.PHONY: lint
lint:
	golangci-lint run ./...

## clean: remove build artifacts
.PHONY: clean
clean:
	@rm -rf $(BUILD_DIR)
	@echo "$(GREEN)Cleaned$(RESET)"

# ----------------------------------------------------------------------------
# Tests
# ----------------------------------------------------------------------------

## test: run all tests
.PHONY: test
test:
	$(GO) test ./... -v

## test/smoke: run database connection smoke test (requires postgres running)
.PHONY: test/smoke
test/smoke:
	$(GO) test ./internal/db/ -v -run TestDatabaseConnection

## test/cover: run tests with coverage report
.PHONY: test/cover
test/cover:
	$(GO) test ./... -coverprofile=coverage.out
	$(GO) tool cover -html=coverage.out -o coverage.html
	@echo "$(GREEN)Coverage report: coverage.html$(RESET)"

# ----------------------------------------------------------------------------
# Migrations
# ----------------------------------------------------------------------------

MIGRATIONS_DIR := ./migrations
PG_CONTAINER   := anomalydetector-postgres-1

define psql
	docker exec -i $(PG_CONTAINER) psql -U $$(grep POSTGRES_USER .env | cut -d= -f2) -d $$(grep POSTGRES_DB .env | cut -d= -f2)
endef

## migrate/up: run all up migrations
.PHONY: migrate/up
migrate/up:
	$(call check-env)
	@echo "$(GREEN)Running migrations...$(RESET)"
	@for f in $(MIGRATIONS_DIR)/*.up.sql; do \
		echo "  applying $$f"; \
		$(call psql) < $$f; \
	done

## migrate/down: run all down migrations in reverse
.PHONY: migrate/down
migrate/down:
	$(call check-env)
	@echo "$(YELLOW)Rolling back migrations...$(RESET)"
	@for f in $$(ls -r $(MIGRATIONS_DIR)/*.down.sql); do \
		echo "  reverting $$f"; \
		$(call psql) < $$f; \
	done

# ----------------------------------------------------------------------------
# Docker
# ----------------------------------------------------------------------------

## docker/build: build the Docker image
.PHONY: docker/build
docker/build:
	$(call check-env)
	docker build -t $(IMAGE) .

## docker/up: start all services (build if needed)
.PHONY: docker/up
docker/up:
	$(call check-env)
	$(COMPOSE) up --build -d

## docker/up/db: start postgres only
.PHONY: docker/up/db
docker/up/db:
	$(call check-env)
	$(COMPOSE) up postgres -d

## docker/down: stop and remove containers
.PHONY: docker/down
docker/down:
	$(COMPOSE) down

## docker/down/v: stop containers and remove volumes
.PHONY: docker/down/v
docker/down/v:
	$(COMPOSE) down -v

## docker/logs: tail logs for all services
.PHONY: docker/logs
docker/logs:
	$(COMPOSE) logs -f

## docker/logs/api: tail api logs
.PHONY: docker/logs/api
docker/logs/api:
	$(COMPOSE) logs -f api

## docker/ps: show running containers
.PHONY: docker/ps
docker/ps:
	$(COMPOSE) ps

# ----------------------------------------------------------------------------
# Dev workflow
# ----------------------------------------------------------------------------

## test/env: spin up test postgres, run all tests, tear down
.PHONY: test/env
test/env:
	@echo "$(GREEN)Starting test environment...$(RESET)"
	$(COMPOSE) -f docker-compose.test.yml up -d --wait
	@echo "$(GREEN)Running tests...$(RESET)"
	POSTGRES_USER=test_user \
	POSTGRES_PASSWORD=test_password \
	POSTGRES_HOST=localhost \
	POSTGRES_PORT=5433 \
	POSTGRES_DB=test_db \
	$(GO) test ./... -v; \
	EXIT_CODE=$$?; \
	$(COMPOSE) -f docker-compose.test.yml down; \
	exit $$EXIT_CODE

## test/env/smoke: spin up test postgres, run smoke test only, tear down
.PHONY: test/env/smoke
test/env/smoke:
	@echo "$(GREEN)Starting test environment...$(RESET)"
	$(COMPOSE) -f docker-compose.test.yml up -d --wait
	@echo "$(GREEN)Running smoke test...$(RESET)"
	POSTGRES_USER=test_user \
	POSTGRES_PASSWORD=test_password \
	POSTGRES_HOST=localhost \
	POSTGRES_PORT=5433 \
	POSTGRES_DB=test_db \
	$(GO) test ./internal/db/ -v -run TestDatabaseConnection; \
	EXIT_CODE=$$?; \
	$(COMPOSE) -f docker-compose.test.yml down; \
	exit $$EXIT_CODE

# ----------------------------------------------------------------------------
# Dev workflow
# ----------------------------------------------------------------------------

## check: fmt + vet + test/env (run before committing)
.PHONY: check
check: fmt vet test/env
