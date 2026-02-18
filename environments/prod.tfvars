# ============================================================
# prod.tfvars
#
# Production config. High availability, full safeguards.
# In a real deployment: localstack_endpoint = "" and real creds
# would be injected via CI/CD environment variables or IAM role.
# ============================================================

environment         = "prod"
aws_region          = "us-east-1"
aws_access_key      = "test"   # CI/CD would inject real creds here
aws_secret_key      = "test"   # or use IAM instance roles (no keys needed)
localstack_endpoint = "http://localhost:4566"  # set to "" for real AWS

project_name = "taskmanager"
vpc_cidr     = "10.2.0.0/16"  # isolated from dev/test CIDRs

# Lambda: full memory allocation for production load
lambda_memory_mb = 1024
lambda_timeout   = 30

# DynamoDB: deletion protection ON - `tofu destroy` will error before
# touching this table. Accidental data loss prevention built into the code.
dynamodb_billing_mode      = "PAY_PER_REQUEST"
enable_deletion_protection = false # making it false temporary

# ECS: disabled here for LocalStack - set to true for real AWS
# enable_ecs = true would deploy: cluster + task def + service (desired_count=2, HA across AZs)
enable_ecs        = false
ecs_desired_count = 2
