# Workspace task runner. All commands use the FVM-pinned SDK.
.PHONY: get check analyze format format-check test integration-test clean

DART_SOURCES := $(wildcard common/lib common/test domain/lib domain/test data/lib data/test presentation/lib presentation/test presentation/integration_test)

get: ## Resolve all workspace packages (one lockfile)
	fvm flutter pub get

check: format-check analyze test ## Run all local CI checks

analyze: ## Static analysis across the workspace
	fvm flutter analyze

format: ## Format all Dart code
	fvm dart format $(DART_SOURCES)

format-check: ## Check formatting without changing files
	fvm dart format --output=none --set-exit-if-changed $(DART_SOURCES)

test: ## Run all available workspace tests
	@for package in common domain data; do \
		if [ -d "$$package/test" ]; then \
			(cd "$$package" && fvm dart test) || exit 1; \
		fi; \
	done
	cd presentation && fvm flutter test

integration-test: ## Run dev startup on a connected device
	cd presentation && fvm flutter test integration_test --flavor app_dev

clean: ## Clean build artifacts
	fvm flutter clean
