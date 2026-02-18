locals {
  prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "OpenTofu"  # Every resource is tagged - try doing that consistently with ClickOps
  }
}

# -----------------------------------------------------------
# Module: Networking
# VPC, public/private subnets, internet gateway, security groups
# NOTE: LocalStack Community mocks VPC - resources are created
# but network isolation is not enforced. Fully functional on real AWS.
# -----------------------------------------------------------
module "networking" {
  source = "./modules/networking"

  prefix      = local.prefix
  vpc_cidr    = var.vpc_cidr
  aws_region  = var.aws_region
  common_tags = local.common_tags
}

# -----------------------------------------------------------
# Module: Storage
# S3 bucket (Lambda artifacts) + DynamoDB table (tasks)
# -----------------------------------------------------------
module "storage" {
  source = "./modules/storage"

  prefix                     = local.prefix
  dynamodb_billing_mode      = var.dynamodb_billing_mode
  enable_deletion_protection = var.enable_deletion_protection
  common_tags                = local.common_tags
}

# -----------------------------------------------------------
# Module: Compute
# Lambda function + ECS cluster/task/service + IAM roles
# -----------------------------------------------------------
module "compute" {
  source = "./modules/compute"

  prefix              = local.prefix
  aws_region          = var.aws_region
  lambda_memory_mb    = var.lambda_memory_mb
  lambda_timeout      = var.lambda_timeout
  enable_ecs          = var.enable_ecs
  ecs_desired_count   = var.ecs_desired_count
  table_name          = module.storage.tasks_table_name
  table_arn           = module.storage.tasks_table_arn
  artifact_bucket     = module.storage.artifact_bucket_name
  vpc_id              = module.networking.vpc_id
  subnet_ids          = module.networking.private_subnet_ids
  security_group_id   = module.networking.lambda_sg_id
  localstack_endpoint = var.localstack_endpoint
  common_tags         = local.common_tags
}

# -----------------------------------------------------------
# Module: API
# API Gateway HTTP API wired to the Lambda function
# -----------------------------------------------------------
module "api" {
  source = "./modules/api"

  prefix            = local.prefix
  environment       = var.environment
  lambda_arn        = module.compute.lambda_arn
  lambda_invoke_arn = module.compute.lambda_invoke_arn
  common_tags       = local.common_tags
}
