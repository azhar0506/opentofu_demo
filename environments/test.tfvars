# ============================================================
# test.tfvars
#
# Mirrors prod config but smaller. Used for integration tests,
# QA, and pre-release validation. Shared by the team.
# ============================================================

environment         = "test"
aws_region          = "us-east-1"
aws_access_key      = "test"
aws_secret_key      = "test"
localstack_endpoint = "http://localhost:4566"

project_name = "taskmanager"
vpc_cidr     = "10.1.0.0/16"  # different CIDR to avoid overlap if running alongside dev

# Lambda: closer to prod sizing
lambda_memory_mb = 256
lambda_timeout   = 15

# DynamoDB: on-demand, no deletion protection (OK to reset between test runs)
dynamodb_billing_mode      = "PAY_PER_REQUEST"
enable_deletion_protection = false

# ECS: disabled (LocalStack Community doesn't support ECS)
# Set enable_ecs = true when deploying to real AWS or LocalStack Pro
enable_ecs        = false
ecs_desired_count = 1
