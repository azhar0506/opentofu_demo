# Demo Walkthrough

A step-by-step guide for presenting this project. Run each step manually so you control the pace.

---

## Before you start

Make sure Docker Desktop is running, then start LocalStack:

```bash
docker-compose up -d
```

Wait for it to be healthy:

```bash
curl -s http://localhost:4566/_localstack/health | jq
```

All services should show `"running"` or `"available"`.

---

## Step 1 — Show the project structure

**Talking point:** Everything is code. No clicking, no tribal knowledge. Git history is your audit log.

Point to:
- `infra/modules/` — reusable modules for networking, storage, compute, API
- `environments/` — the only thing that differs between dev/test/prod is the tfvars file
- `src/lambda/handler.py` — the actual application code

---

## Step 2 — tofu init

```bash
make init
```

**Talking point:** Downloads providers. Like `npm install` but for infrastructure. Run once.

---

## Step 3 — tofu plan (the key differentiator)

```bash
make plan-dev
```

**Talking point:** This is what CDK and ClickOps cannot give you. Before anything touches your infrastructure:

- Every resource that will be created is listed
- Every attribute value is shown
- Changes are shown as diffs (+/-)
- The plan can be reviewed in a PR before anyone applies it

With CDK, `cdk deploy` goes straight to CloudFormation. You find out what was created after the fact.

---

## Step 4 — tofu apply

```bash
make apply-dev
```

**Talking point:** Applies exactly what the plan showed. Nothing more, nothing less.

---

## Step 5 — Inspect state

```bash
make status
```

**Talking point:** The state file is your source of truth. You can see every resource that was created and all their connection details — no clicking around a console.

Get the API endpoint:

```bash
BASE=$(tofu -chdir=infra output -raw api_endpoint)
echo $BASE
```

---

## Step 6 — Test the live API

Create a task:

```bash
curl -s -X POST "$BASE/tasks" \
  -H "Content-Type: application/json" \
  -d '{"title":"Demo task","status":"pending"}' | jq
```

List tasks:

```bash
curl -s "$BASE/tasks" | jq
```

**Talking point:** API Gateway → Lambda → DynamoDB. All running locally in Docker. No AWS account, no cost, no waiting for cloud deploys.

---

## Step 7 — Incremental change demo

**Talking point:** This is the day-to-day workflow. You make a change, review the plan, apply only what changed.

Open `environments/dev.tfvars` and change Lambda memory from 128 to 512:

```
lambda_memory_mb = 512
```

Run plan:

```bash
make plan-dev
```

Point out: only 1 resource shows as changing. Everything else is unchanged. Apply it:

```bash
make apply-dev
```

Revert `dev.tfvars` back to 128 when done.

---

## Step 8 — Multi-environment demo

**Talking point:** This is where OpenTofu beats CDK and ClickOps hardest. The module code is identical across all environments. Only the tfvars change. Each workspace has isolated state — they cannot collide.

First show the config differences:

```bash
make diff
```

Then deploy dev and test side by side:

```bash
make apply-dev
make apply-test
```

Show both workspaces live:

```bash
tofu -chdir=infra workspace list
```

Show each environment's endpoint:

```bash
for ws in dev test; do
  tofu -chdir=infra workspace select $ws > /dev/null 2>&1
  endpoint=$(tofu -chdir=infra output -raw api_endpoint 2>/dev/null)
  echo "$ws → $endpoint"
done
```

**Key point:** Same module code. Lambda memory is 128 MB in dev, 256 MB in test. Two independent deployments.

---

## Step 9 — CDK comparison

Open `cdk_comparison/stack.py` and point out:

1. **Every import is AWS-specific** (`aws_cdk.aws_lambda`, `aws_cdk.aws_dynamodb`, etc.) — OpenTofu HCL works with 3000+ providers. Swap `aws` for `google` or `azurerm`.

2. **Hidden resources** — `ec2.Vpc(..., nat_gateways=1)` silently creates ~30 resources. You won't know which ones until after the deploy. OpenTofu plan shows every resource before creation.

3. **No plan step** — `cdk deploy` goes straight to CloudFormation. Failures surface as CloudFormation events, not your code.

4. **Local testing** — CDK needs a separate tool (CDK Local). OpenTofu + LocalStack is one `docker-compose.yml`.

---

## Step 10 — Cleanup

```bash
make destroy-dev
make destroy-test
docker-compose down
```

**Talking point:** Clean teardown of everything in one command. Try doing that with ClickOps.

> If you deployed prod: disable deletion protection first, then destroy.
> ```bash
> cd infra && tofu workspace select prod
> tofu apply -var-file=../environments/prod.tfvars -var="enable_deletion_protection=false" -auto-approve
> tofu destroy -var-file=../environments/prod.tfvars -var="enable_deletion_protection=false" -auto-approve
> ```
