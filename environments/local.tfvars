# ============================================================
# local.tfvars - LocalStack environment
#
# DEMO POINT: This file is the ONLY thing that changes between
# local and production. The infrastructure code is identical.
# ============================================================

environment         = "local"
aws_region          = "us-east-1"
aws_access_key      = "test"
aws_secret_key      = "test"
localstack_endpoint = "http://localhost:4566"

project_name          = "taskmanager"
vpc_cidr              = "10.0.0.0/16"
lambda_memory_mb      = 256
dynamodb_billing_mode = "PAY_PER_REQUEST"
enable_ecs            = false
ecs_desired_count     = 0
