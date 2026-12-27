# Run "make" to list the commands.
#   make plan  EX=02-s3-bucket      work with an example
#   make live-plan ENV=dev          work with a real environment

TF ?= terraform
TF_DOCS ?= docker run --rm -u $(shell id -u) -v $(CURDIR):/repo -w /repo quay.io/terraform-docs/terraform-docs:0.25.1
export TF
export TF_PLUGIN_CACHE_DIR ?= $(CURDIR)/.cache/plugins

.DEFAULT_GOAL := help
.PHONY: help list fmt check test scan docs docs-check whoami init plan apply output destroy \
        bootstrap live-init live-plan live-apply live-destroy clean _ex _env

help: ## Show this help
	@awk -F ':.*## ' '/^[a-z-]+:.*## / { printf "  %-14s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

list: ## List the examples
	@ls examples | grep '^[0-9]'

##### Quality: no AWS account needed

fmt: ## Format all files
	$(TF) fmt -recursive

check: ## Check formatting, validate and test everything against a fake AWS
	$(TF) fmt -recursive -check -diff
	./scripts/check.sh

test: _ex ## Validate and test one example (EX=...)
	./scripts/check.sh examples/$(EX)

scan: ## Look for insecure settings with Trivy
	trivy config --exit-code 1 --severity HIGH,CRITICAL --ignorefile .trivyignore \
		--skip-dirs '**/.terraform' --skip-dirs .cache .

docs: ## Update the input and output tables in the module READMEs (needs Docker)
	@set -e; for m in modules/*/; do $(TF_DOCS) -c .terraform-docs.yml $$m; done

docs-check: ## Fail if those tables are out of date (needs Docker)
	@set -e; for m in modules/*/; do $(TF_DOCS) -c .terraform-docs.yml --output-check $$m; done

##### Examples

whoami: ## Show which AWS account you would deploy to
	@aws sts get-caller-identity

init: _ex
	@mkdir -p $(TF_PLUGIN_CACHE_DIR)
	@$(TF) -chdir=examples/$(EX) init -input=false > /dev/null

plan: init ## Preview an example (EX=...)
	$(TF) -chdir=examples/$(EX) plan

apply: init ## Deploy an example, after confirmation (EX=...)
	$(TF) -chdir=examples/$(EX) apply

output: _ex ## Show the outputs of a deployed example (EX=...)
	$(TF) -chdir=examples/$(EX) output

destroy: init ## Delete everything an example created (EX=...)
	$(TF) -chdir=examples/$(EX) destroy

##### Real environments

bootstrap: ## Once per account: create the state bucket and write live/backend.hcl
	@mkdir -p $(TF_PLUGIN_CACHE_DIR)
	$(TF) -chdir=bootstrap init -input=false
	$(TF) -chdir=bootstrap apply
	$(TF) -chdir=bootstrap output -raw backend_config > live/backend.hcl
	@echo "Wrote live/backend.hcl"

live-init: _env
	@test -f live/backend.hcl || { echo "live/backend.hcl is missing. Run: make bootstrap"; exit 1; }
	@mkdir -p $(TF_PLUGIN_CACHE_DIR)
	@$(TF) -chdir=live/$(ENV) init -input=false -reconfigure -backend-config=../backend.hcl > /dev/null

live-plan: live-init ## Preview an environment and save the plan (ENV=dev|prod)
	$(TF) -chdir=live/$(ENV) plan -out=$(ENV).tfplan

live-apply: live-init ## Apply exactly the plan saved by live-plan (ENV=dev|prod)
	@test -f live/$(ENV)/$(ENV).tfplan || { echo "No saved plan. Run: make live-plan ENV=$(ENV)"; exit 1; }
	$(TF) -chdir=live/$(ENV) apply $(ENV).tfplan
	@rm -f live/$(ENV)/$(ENV).tfplan

live-destroy: live-init ## Delete an environment, after confirmation (ENV=dev|prod)
	$(TF) -chdir=live/$(ENV) destroy

clean: ## Remove downloaded providers and build files (never state)
	find . -type d \( -name .terraform -o -name .build \) -prune -exec rm -rf {} +
	rm -rf .cache

_ex:
	@test -n "$(EX)" && test -d "examples/$(EX)" || { echo "Set EX to one of:"; ls examples | grep '^[0-9]'; exit 1; }

_env:
	@test -n "$(ENV)" && test -d "live/$(ENV)" || { echo "Set ENV to one of:"; ls -d live/*/ | xargs -n1 basename; exit 1; }
