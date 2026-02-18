# ============================================================
# Makefile - Task Manager OpenTofu Demo
#
# DEMO POINT: One command deploys any environment.
# The module code never changes - only the workspace + tfvars.
#
# Usage:
#   make init            # Download providers (run once)
#   make plan-dev        # Preview dev changes
#   make apply-dev       # Deploy dev
#   make plan-test       # Preview test changes
#   make apply-test      # Deploy test
#   make plan-prod       # Preview prod changes
#   make apply-prod      # Deploy prod
#   make status          # Show all workspaces + deployed resources
#   make destroy-dev     # Tear down dev
# ============================================================

INFRA_DIR := infra
TOFU      := tofu

.PHONY: init plan-dev apply-dev plan-test apply-test plan-prod apply-prod \
        destroy-dev destroy-test destroy-prod status clean diff

# -------------------------------------------------------
# Bootstrap
# -------------------------------------------------------
init:
	cd $(INFRA_DIR) && $(TOFU) init

# -------------------------------------------------------
# Workspace management (creates if missing, selects if exists)
# -------------------------------------------------------
.workspace-%:
	cd $(INFRA_DIR) && \
	  $(TOFU) workspace new $* 2>/dev/null || $(TOFU) workspace select $*

# -------------------------------------------------------
# Plan targets  (no changes applied)
# -------------------------------------------------------
plan-dev: .workspace-dev
	cd $(INFRA_DIR) && $(TOFU) plan -var-file=../environments/dev.tfvars

plan-test: .workspace-test
	cd $(INFRA_DIR) && $(TOFU) plan -var-file=../environments/test.tfvars

plan-prod: .workspace-prod
	cd $(INFRA_DIR) && $(TOFU) plan -var-file=../environments/prod.tfvars

# -------------------------------------------------------
# Apply targets
# -------------------------------------------------------
apply-dev: .workspace-dev
	cd $(INFRA_DIR) && $(TOFU) apply -var-file=../environments/dev.tfvars -auto-approve

apply-test: .workspace-test
	cd $(INFRA_DIR) && $(TOFU) apply -var-file=../environments/test.tfvars -auto-approve

apply-prod: .workspace-prod
	@echo "Deploying to PROD. Confirm? [y/N]" && read ans && [ $${ans:-N} = y ]
	cd $(INFRA_DIR) && $(TOFU) apply -var-file=../environments/prod.tfvars

# -------------------------------------------------------
# Destroy targets
# -------------------------------------------------------
destroy-dev: .workspace-dev
	cd $(INFRA_DIR) && $(TOFU) destroy -var-file=../environments/dev.tfvars -auto-approve

destroy-test: .workspace-test
	cd $(INFRA_DIR) && $(TOFU) destroy -var-file=../environments/test.tfvars -auto-approve

destroy-prod: .workspace-prod
	@echo "Destroying PROD. This cannot be undone. Confirm? [y/N]" && read ans && [ $${ans:-N} = y ]
	cd $(INFRA_DIR) && $(TOFU) destroy -var-file=../environments/prod.tfvars

# -------------------------------------------------------
# Status - see all environments at once
# -------------------------------------------------------
status:
	@echo ""
	@echo "=== Workspaces ==="
	cd $(INFRA_DIR) && $(TOFU) workspace list
	@echo ""
	@echo "=== Resources in current workspace ==="
	cd $(INFRA_DIR) && $(TOFU) state list 2>/dev/null || echo "(no state yet)"
	@echo ""
	@echo "=== Outputs ==="
	cd $(INFRA_DIR) && $(TOFU) output 2>/dev/null || echo "(no outputs yet)"

# -------------------------------------------------------
# Show diff between environments (config only, not live state)
# -------------------------------------------------------
diff:
	@echo ""
	@echo "=== dev vs test vs prod config comparison ==="
	@echo ""
	@printf "%-35s %-20s %-20s %-20s\n" "Variable" "dev" "test" "prod"
	@printf "%-35s %-20s %-20s %-20s\n" "--------" "---" "----" "----"
	@printf "%-35s %-20s %-20s %-20s\n" \
	  "lambda_memory_mb" \
	  "$$(grep lambda_memory_mb environments/dev.tfvars  | awk '{print $$3}')" \
	  "$$(grep lambda_memory_mb environments/test.tfvars | awk '{print $$3}')" \
	  "$$(grep lambda_memory_mb environments/prod.tfvars | awk '{print $$3}')"
	@printf "%-35s %-20s %-20s %-20s\n" \
	  "lambda_timeout" \
	  "$$(grep lambda_timeout environments/dev.tfvars  | awk '{print $$3}')" \
	  "$$(grep lambda_timeout environments/test.tfvars | awk '{print $$3}')" \
	  "$$(grep lambda_timeout environments/prod.tfvars | awk '{print $$3}')"
	@printf "%-35s %-20s %-20s %-20s\n" \
	  "ecs_desired_count" \
	  "$$(grep ecs_desired_count environments/dev.tfvars  | awk '{print $$3}')" \
	  "$$(grep ecs_desired_count environments/test.tfvars | awk '{print $$3}')" \
	  "$$(grep ecs_desired_count environments/prod.tfvars | awk '{print $$3}')"
	@printf "%-35s %-20s %-20s %-20s\n" \
	  "enable_deletion_protection" \
	  "$$(grep enable_deletion_protection environments/dev.tfvars  | awk '{print $$3}')" \
	  "$$(grep enable_deletion_protection environments/test.tfvars | awk '{print $$3}')" \
	  "$$(grep enable_deletion_protection environments/prod.tfvars | awk '{print $$3}')"
	@printf "%-35s %-20s %-20s %-20s\n" \
	  "vpc_cidr" \
	  "$$(grep vpc_cidr environments/dev.tfvars  | awk '{print $$3}')" \
	  "$$(grep vpc_cidr environments/test.tfvars | awk '{print $$3}')" \
	  "$$(grep vpc_cidr environments/prod.tfvars | awk '{print $$3}')"
	@echo ""

clean:
	rm -rf $(INFRA_DIR)/.terraform $(INFRA_DIR)/.terraform.lock.hcl build/
