IMAGE ?= github-mcp-http
TAG   ?= dev

GITHUB_MCP_SERVER_VERSION ?= v0.31.0
MCP_PROXY_VERSION         ?= 0.11.0
UV_VERSION                ?= 0.6.3
PYTHON_VERSION            ?= 3.12

PORT ?= 8080

BUILD_ARGS = \
	--build-arg GITHUB_MCP_SERVER_VERSION=$(GITHUB_MCP_SERVER_VERSION) \
	--build-arg MCP_PROXY_VERSION=$(MCP_PROXY_VERSION) \
	--build-arg UV_VERSION=$(UV_VERSION) \
	--build-arg PYTHON_VERSION=$(PYTHON_VERSION)

.PHONY: build
build: ## Build the Docker image for the local platform
	docker build $(BUILD_ARGS) -t $(IMAGE):$(TAG) .

.PHONY: run
run: ## Run the image locally (requires GITHUB_PERSONAL_ACCESS_TOKEN env var)
	docker run --rm \
		-e GITHUB_PERSONAL_ACCESS_TOKEN \
		-p $(PORT):$(PORT) \
		-e PORT=$(PORT) \
		$(IMAGE):$(TAG)

.PHONY: build-multiarch
build-multiarch: ## Build a multi-arch image (linux/amd64 + linux/arm64) and load into Docker
	docker buildx build $(BUILD_ARGS) \
		--platform linux/amd64,linux/arm64 \
		-t $(IMAGE):$(TAG) \
		--load \
		.

.PHONY: help
help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

.DEFAULT_GOAL := help
