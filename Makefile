.PHONY: help up verify down all

help:   ## Show available targets
	@grep -E '^[a-z]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  make %-8s %s\n", $$1, $$2}'

up:     ## Deploy the 3-node Talos cluster and the demo workload
	@./scripts/deploy.sh

verify: ## Run all health and workload checks
	@./scripts/verify.sh

down:   ## Destroy the cluster and delete generated credentials
	@./scripts/destroy.sh

all: up verify ## Deploy, then verify
