.DEFAULT_GOAL := help
SHELL := /bin/bash

# Compose files. The VPS override layers TLS and login on top of the same stack.
COMPOSE := docker compose -f docker-compose.all-in-one.yml
COMPOSE_VPS := $(COMPOSE) -f docker-compose.vps.yml

# sre-control mounts the repo at this same absolute path, so compose paths resolve identically.
export WORKSHOP_DIR := $(CURDIR)

.PHONY: help env build up down ps logs check e2e score chaos chaos-reset

help: ## List every target
	@grep -E '^[a-z0-9-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[33m%-12s\033[0m %s\n", $$1, $$2}'

env: ## Add any missing generated secrets to .env (never overwrites a value)
	@uv run --quiet python scripts/generate_env.py; rc=$$?; \
	if [ $$rc -eq 2 ]; then \
	  HYPERDX_API_KEY=pending $(COMPOSE) up -d --wait clickstack; \
	  echo "Paste the HyperDX key: open http://localhost:8080, create your account, copy Team Settings > Ingestion API Key into HYPERDX_API_KEY in .env, then run make up again."; \
	fi; exit $$rc

build: env ## Build the local images, including both subscription-app releases
	$(COMPOSE) build
	APP_RELEASE=v2 $(COMPOSE) build subscription-app

up: build ## Start the stack, wait until every service is healthy, create the workshop logins
	$(COMPOSE) up -d --wait clickstack || { $(COMPOSE) restart clickstack && $(COMPOSE) up -d --wait clickstack; }
	$(COMPOSE) up -d --wait --wait-timeout 600
	@uv run --quiet python scripts/bootstrap_users.py

up-vps: build ## On a VPS: the same stack behind Caddy with TLS, only ports 80 and 443 open
	$(COMPOSE_VPS) up -d --wait --wait-timeout 900
	@uv run --quiet python scripts/bootstrap_users.py

down: ## Stop the stack (data is kept)
	$(COMPOSE) --profile browser-load down

ps: ## Show service health
	$(COMPOSE) ps

logs: ## Follow logs for one service: make logs SERVICE=sre-control
	$(COMPOSE) logs -f $(SERVICE)

check: ## Lint, prose, plain English in the lessons, unit and structural tests (no Docker, no model spend)
	@mkdir -p artifacts && rm -f artifacts/junit.xml
	@uv run --quiet python scripts/tree_hash.py --all > artifacts/check-tree.txt
	uv run --quiet ruff check .
	uv run --quiet ruff format --check .
	uv run --quiet python scripts/check_prose.py
	node scripts/learner-clarity.mjs
	node scripts/plain-rules.mjs README.md docs/learner/*.md docs/walkthrough.md k8s/README.md
	node scripts/app-hook.mjs docs/learner/00-setup.md
	python3 scripts/kaas/check-quality.py
	@test -d scripts/mermaid/node_modules || (cd scripts/mermaid && npm ci --silent --no-audit --no-fund)
	node scripts/check-mermaid.mjs $$(git ls-files -co --exclude-standard '*.md')
	uv run --quiet pytest --continue-on-collection-errors --junitxml=artifacts/junit.xml

e2e: up ## Full stack, real model, real browser; writes artifacts/playwright.json
	@mkdir -p artifacts evidence/screens && rm -f artifacts/playwright.json artifacts/run-state.json
	cd e2e && npm ci --silent && npx playwright install chromium
	trap 'uv run --quiet python $(CURDIR)/scripts/chaos.py reset' EXIT; \
		uv run --quiet python scripts/tree_hash.py > artifacts/e2e-tree.txt && \
		cd e2e && npx playwright test

score: ## Score the build 0 to 100 from the latest check and e2e results
	@uv run --quiet python scripts/score.py

chaos: ## Inject a failure: make chaos SCENARIO=bad-release|docs-hang
	uv run --quiet python scripts/chaos.py $(SCENARIO)

exercise: ## Check a workshop exercise against its solution: make exercise N=2
	uv run --quiet python scripts/exercise.py $(N)

chaos-reset: ## Undo every injected failure
	uv run --quiet python scripts/chaos.py reset
