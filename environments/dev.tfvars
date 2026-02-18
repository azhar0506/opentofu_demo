# ============================================================
# dev.tfvars
#
# Cheap, fast iteration. No prod safeguards.
# Designed for a single developer's inner loop.
# ============================================================

environment         = "dev"
aws_region          = "us-east-1"
aws_access_key      = "test"
aws_secret_key      = "test"
localstack_endpoint = "http://localhost:4566"

project_name = "taskmanager"
vpc_cidr     = "10.0.0.0/16"

# Lambda: small, fast cold starts acceptable in dev
lambda_memory_mb = 128
lambda_timeout   = 10

# DynamoDB: on-demand, no deletion protection
dynamodb_billing_mode      = "PAY_PER_REQUEST"
enable_deletion_protection = false

# ECS: disabled (LocalStack Community doesn't support ECS)
# Set enable_ecs = true when deploying to real AWS or LocalStack Pro
enable_ecs        = false
ecs_desired_count = 0
