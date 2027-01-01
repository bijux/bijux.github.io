# Shared Bijux docs shell synchronization and contract enforcement.

PYTHON_BIN ?= $(shell command -v python3 2>/dev/null)
UV_BIN ?= $(shell command -v uv 2>/dev/null)
DOCS_REQUIREMENTS ?= configs/docs/requirements-docs.txt
BIJUX_UI_REF ?= $(strip $(shell cat .github/standards/bijux-ui.sha))
BIJUX_UI_ROOT ?= $(abspath artifacts/accepted-ui/$(BIJUX_UI_REF))
export BIJUX_UI_REF BIJUX_UI_ROOT
BIJUX_UI_MATERIALIZER ?= .bijux/shared/bijux-checks/scripts/materialize-ui-source.sh
BIJUX_DOCS_SYNC_SCRIPT ?= $(BIJUX_UI_ROOT)/v1/tooling/sync_docs.sh
BIJUX_DOCS_SOT_GUARD ?= .bijux/shared/bijux-checks/scripts/verify-documentation-components.sh
BIJUX_DOCS_CONTRACT_GUARD ?= $(BIJUX_UI_ROOT)/v1/shared/bijux-docs/tooling/quality/validate_bijux_docs_contract.py
BIJUX_DOCS_ARTIFACTS_DIR ?= artifacts/bijux-docs
BIJUX_DOCS_LOG_DIR ?= $(BIJUX_DOCS_ARTIFACTS_DIR)/logs
BIJUX_DOCS_PYCACHE_DIR ?= $(BIJUX_DOCS_ARTIFACTS_DIR)/pycache
BIJUX_DOCS_XDG_CACHE_DIR ?= $(BIJUX_DOCS_ARTIFACTS_DIR)/xdg_cache
BIJUX_DOCS_HYPOTHESIS_DIR ?= $(BIJUX_DOCS_ARTIFACTS_DIR)/hypothesis
BIJUX_DOCS_CONTRACT_VENV_DIR ?= $(BIJUX_DOCS_ARTIFACTS_DIR)/venv

ifeq ($(strip $(UV_BIN)),)
BIJUX_DOCS_CONTRACT_RUN = "$(PYTHON_BIN)"
else
BIJUX_DOCS_CONTRACT_RUN = UV_PROJECT_ENVIRONMENT="$(BIJUX_DOCS_CONTRACT_VENV_DIR)" "$(UV_BIN)" run --with-requirements "$(DOCS_REQUIREMENTS)" python
endif

.PHONY: bijux-ui-source bijux-docs-sync bijux-docs-check shell-sync shell-check

bijux-ui-source: ## Materialize the pinned UI documentation source
	@bash "$(BIJUX_UI_MATERIALIZER)"

bijux-docs-sync: bijux-ui-source ## Synchronize shared Bijux docs shell into docs assets
	@mkdir -p "$(BIJUX_DOCS_LOG_DIR)"
	@bash -o pipefail -c 'BIJUX_UI_OFFLINE=1 bash "$(BIJUX_DOCS_SYNC_SCRIPT)" 2>&1 | tee "$(BIJUX_DOCS_LOG_DIR)/sync.log"'

bijux-docs-check: bijux-ui-source ## Validate Bijux docs shell contract and drift checks
	@mkdir -p "$(BIJUX_DOCS_LOG_DIR)" "$(BIJUX_DOCS_PYCACHE_DIR)" "$(BIJUX_DOCS_XDG_CACHE_DIR)" "$(BIJUX_DOCS_HYPOTHESIS_DIR)" "$(BIJUX_DOCS_CONTRACT_VENV_DIR)"
	@bash -o pipefail -c 'PYTHONPYCACHEPREFIX="$(abspath $(BIJUX_DOCS_PYCACHE_DIR))" XDG_CACHE_HOME="$(abspath $(BIJUX_DOCS_XDG_CACHE_DIR))" HYPOTHESIS_STORAGE_DIRECTORY="$(abspath $(BIJUX_DOCS_HYPOTHESIS_DIR))" $(BIJUX_DOCS_CONTRACT_RUN) "$(BIJUX_DOCS_CONTRACT_GUARD)" . 2>&1 | tee "$(BIJUX_DOCS_LOG_DIR)/contract.log"'
	@bash -o pipefail -c 'bash "$(BIJUX_DOCS_SOT_GUARD)" 2>&1 | tee "$(BIJUX_DOCS_LOG_DIR)/source-of-truth.log"'

# Backward-compatible aliases.
shell-sync: bijux-docs-sync ## Alias for bijux-docs-sync
shell-check: bijux-docs-check ## Alias for bijux-docs-check
