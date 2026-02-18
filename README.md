# OpenTofu + LocalStack Demo

A working demo showing why **OpenTofu** is better than CDK or ClickOps for infrastructure management.

Deploys a **Task Manager API** (API Gateway → Lambda → DynamoDB) with full networking (VPC, subnets, security groups) and IAM roles — all running **locally** via LocalStack. No AWS account needed.

---

## What this demonstrates

| Capability | OpenTofu | CDK | ClickOps |
|---|---|---|---|
| Preview changes before applying | `tofu plan` | `cdk diff` (not default) | No |
| State management / audit trail | Built-in state file | CloudFormation | No |
| Local testing without AWS | LocalStack (one compose file) | CDK Local (separate tool) | No |
| Multi-environment from same code | workspaces + tfvars | Manual config | No |
| Works with non-AWS providers | 3000+ providers | AWS only | — |
| Open source / no vendor lock-in | Linux Foundation, MPL-2.0 | AWS (Apache 2.0) | — |

---

## Prerequisites

| Tool | Install | Check |
|---|---|---|
| OpenTofu | `brew install opentofu` | `tofu version` |
| Docker Desktop | [docker.com](https://www.docker.com/products/docker-desktop/) | `docker ps` |
| Python 3 | pre-installed on macOS | `python3 --version` |
| jq (optional) | `brew install jq` | `jq --version` |

---

## Quick start

```bash
# 1. Start Docker Desktop (if not running)
open -a Docker

# 2. Start LocalStack
docker-compose up -d

# 3. Wait for it to be healthy
curl -s http://localhost:4566/_localstack/health | jq

# 4. Download providers (one-time)
make init

# 5. Deploy the dev environment
make apply-dev

# 6. Get your API endpoint
tofu -chdir=infra output api_endpoint
```

---

## Project structure

```
OpenTofu_demo/
├── docker-compose.yml          # LocalStack - all AWS services on localhost:4566
├── Makefile                    # Shorthand for workspace + apply/destroy per environment
├── environments/
│   ├── dev.tfvars              # Lambda 128MB, ECS off, no deletion protection
│   ├── test.tfvars             # Lambda 256MB, ECS off, no deletion protection
│   └── prod.tfvars             # Lambda 1024MB, ECS off, deletion protection ON
├── infra/
│   ├── providers.tf            # AWS provider - points to LocalStack or real AWS
│   ├── variables.tf            # All input variables with defaults
│   ├── main.tf                 # Root module - wires all modules together
│   ├── outputs.tf              # API endpoint, table name, function name, etc.
│   └── modules/
│       ├── networking/         # VPC, subnets, internet gateway, security groups
│       ├── storage/            # S3 bucket (Lambda artifacts) + DynamoDB table
│       ├── compute/            # Lambda function + IAM roles (+ ECS when enabled)
│       └── api/                # API Gateway REST API, routes, Lambda integration
├── src/lambda/
│   └── handler.py              # Python CRUD handler for the Tasks API
└── cdk_comparison/
    └── stack.py                # Equivalent CDK code - shows the contrast
```

---

## Environment differences

```
make diff
```

| Variable | dev | test | prod |
|---|---|---|---|
| `lambda_memory_mb` | 128 | 256 | 1024 |
| `lambda_timeout` | 10 | 15 | 30 |
| `ecs_desired_count` | 0 | 1 | 2 |
| `enable_deletion_protection` | false | false | **true** |
| `vpc_cidr` | 10.0.0.0/16 | 10.1.0.0/16 | 10.2.0.0/16 |

The module code is **identical** across all environments. Only the tfvars change.

---

## Make commands

```bash
# All commands run from the project root (~/Documents/OpenTofu_demo)

make init           # Download providers (run once after clone)
make diff           # Show config comparison table across environments

make plan-dev       # Preview dev changes (no apply)
make apply-dev      # Deploy dev environment
make destroy-dev    # Tear down dev environment

make plan-test      # Preview test changes
make apply-test     # Deploy test environment
make destroy-test   # Tear down test environment

make plan-prod      # Preview prod changes
make apply-prod     # Deploy prod (asks for confirmation)
make destroy-prod   # Tear down prod (asks for confirmation)

make status         # Show workspaces + resources in current workspace
```

> **All `tofu` commands must run from `infra/`** (or use `-chdir=infra` from the root).
> The Makefile handles this automatically.

---

## Raw tofu commands

```bash
cd infra/

# Initialize
tofu init

# Work with workspaces
tofu workspace list
tofu workspace select dev
tofu workspace select test
tofu workspace select prod

# Plan and apply
tofu plan -var-file=../environments/dev.tfvars
tofu apply -var-file=../environments/dev.tfvars -auto-approve
tofu destroy -var-file=../environments/dev.tfvars -auto-approve

# Inspect state
tofu state list
tofu output
tofu output -raw api_endpoint
```

---

## Testing the API

After `make apply-dev`, grab the endpoint:

```bash
BASE=$(tofu -chdir=infra output -raw api_endpoint)
echo $BASE
```

### Create a task

```bash
curl -s -X POST "$BASE/tasks" \
  -H "Content-Type: application/json" \
  -d '{"title":"My first task","status":"pending"}' | jq
```

Response:
```json
{
  "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
  "title": "My first task",
  "description": "",
  "status": "pending",
  "created_at": "2026-02-17T09:00:00.000000+00:00"
}
```

> Copy the `id` from the response — you'll need it for get and delete.

---

### List all tasks

```bash
curl -s "$BASE/tasks" | jq
```

Response:
```json
[
  {
    "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
    "title": "My first task",
    "description": "",
    "status": "pending",
    "created_at": "2026-02-17T09:00:00.000000+00:00"
  }
]
```

---

### Get one task

```bash
curl -s "$BASE/tasks/a1b2c3d4-e5f6-7890-abcd-ef1234567890" | jq
```

Response:
```json
{
  "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
  "title": "My first task",
  "description": "",
  "status": "pending",
  "created_at": "2026-02-17T09:00:00.000000+00:00"
}
```

---

### Delete a task

```bash
curl -s -o /dev/null -w "%{http_code}\n" -X DELETE "$BASE/tasks/a1b2c3d4-e5f6-7890-abcd-ef1234567890"
```

Response:
```
204
```

> 204 means deleted successfully. No response body.

---

## Incremental change demo

This shows the power of `tofu plan` — you can see exactly what will change before touching anything.

Edit `environments/dev.tfvars` and bump Lambda memory from 128 to 512:

```
lambda_memory_mb = 512
```

Then run plan:

```bash
make plan-dev
```

The output will show only the Lambda resource is changing. Everything else is unchanged. Apply it:

```bash
make apply-dev
```

Then revert it back to 128 when done.

---

## The key demo moment

Deploy all three environments simultaneously:

```bash
make apply-dev
make apply-test

# NOTE: prod uses -auto-approve disabled by default
# Run directly for the demo:
cd infra && (tofu workspace new prod 2>/dev/null || tofu workspace select prod) \
  && tofu apply -var-file=../environments/prod.tfvars -auto-approve
```

Then show them all live at once:

```bash
tofu -chdir=infra workspace list
# Output:
#   default
# * prod
#   dev
#   test

for ws in dev test prod; do
  tofu -chdir=infra workspace select $ws > /dev/null 2>&1
  endpoint=$(tofu -chdir=infra output -raw api_endpoint 2>/dev/null)
  echo "$ws → $endpoint"
done
```

---

## LocalStack limitations (Community edition)

| Service | Status |
|---|---|
| API Gateway (v1 REST) | ✅ Fully working |
| Lambda (Python) | ✅ Fully working |
| DynamoDB | ✅ Fully working |
| S3 | ✅ Fully working |
| IAM | ✅ Simulated |
| VPC / EC2 | ✅ Mocked (created but not network-isolated) |
| ECS | ❌ Pro only — `enable_ecs = false` in all tfvars |
| API Gateway v2 (HTTP API) | ❌ Pro only — using v1 REST API instead |

ECS and the networking code are still in the repo — they deploy fine on real AWS or LocalStack Pro. The `enable_ecs` flag gates them cleanly.

---

## CDK comparison

`cdk_comparison/stack.py` contains the equivalent CDK code for the same infrastructure. Key differences:

- **No plan step** — `cdk deploy` goes straight to CloudFormation
- **AWS-only** — every import is `aws_cdk.aws_*`, non-portable
- **Hidden resources** — `ec2.Vpc(..., nat_gateways=1)` silently creates ~30 resources
- **Debug hell** — failures surface as CloudFormation events, not your code
- **Separate local tool** — CDK Local needed for local testing; OpenTofu just uses LocalStack natively

---

## Cleanup

```bash
make destroy-dev
make destroy-test
# prod requires confirmation:
make destroy-prod

docker-compose down
```
