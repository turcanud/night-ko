# Workspace task runner. All commands use the FVM-pinned SDK.
# ponytail: no .ONESHELL — recipes `cd` per line; switch to subshells before enabling it.
SHELL := bash
.SHELLFLAGS := -eu -o pipefail -c
.DELETE_ON_ERROR:
MAKEFLAGS += --warn-undefined-variables --no-builtin-rules
.DEFAULT_GOAL := help
.PHONY: help get dev check analyze format format-check test integration-test clean

FLAVOR ?= app_dev

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

DART_SOURCES := $(wildcard common/lib common/test domain/lib domain/test data/lib data/test presentation/lib presentation/test presentation/integration_test)

get: ## Resolve all workspace packages (one lockfile)
	fvm flutter pub get

dev: ## Run the app on a connected device (FLAVOR=app_dev|app_test|app_prod)
	cd presentation && fvm flutter run --flavor $(FLAVOR)

check: format-check analyze test ## Run all local CI checks

analyze: ## Static analysis across the workspace
	fvm flutter analyze

format: ## Format all Dart code
	fvm dart format $(DART_SOURCES)

format-check: ## Check formatting without changing files
	fvm dart format --output=none --set-exit-if-changed $(DART_SOURCES)

test: ## Run all available workspace tests
	@for package in common domain; do \
		if [ -d "$$package/test" ]; then \
			(cd "$$package" && fvm dart test) || exit 1; \
		fi; \
	done
	cd data && fvm flutter test
	cd presentation && fvm flutter test

integration-test: ## Run dev startup on a connected device
	cd presentation && fvm flutter test integration_test --flavor app_dev

clean: ## Clean build artifacts
	fvm flutter clean
