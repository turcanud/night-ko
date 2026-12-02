# Workspace task runner. All commands use the FVM-pinned SDK.
.PHONY: get analyze clean

get: ## Resolve all workspace packages (one lockfile)
	fvm flutter pub get

analyze: ## Static analysis across the workspace
	fvm flutter analyze

clean: ## Clean build artifacts
	fvm flutter clean
