terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

# -----------------------------------------------------------
# DEMO POINT: One provider block is all it takes to redirect
# all infrastructure to LocalStack (local) or real AWS (prod).
# With CDK, you'd need to configure CDK Local separately and
# it still doesn't give you a plan before deploying.
# -----------------------------------------------------------
provider "aws" {
  region     = var.aws_region
  access_key = var.aws_access_key
  secret_key = var.aws_secret_key

  # When localstack_endpoint is set, all API calls go to LocalStack.
  # Remove this block (or set to null) to deploy to real AWS.
  dynamic "endpoints" {
    for_each = var.localstack_endpoint != "" ? [1] : []
    content {
      s3             = var.localstack_endpoint
      lambda         = var.localstack_endpoint
      dynamodb       = var.localstack_endpoint
      apigateway     = var.localstack_endpoint
      apigatewayv2   = var.localstack_endpoint
      iam            = var.localstack_endpoint
      sts            = var.localstack_endpoint
      ec2            = var.localstack_endpoint
      ecs            = var.localstack_endpoint
      cloudwatchlogs = var.localstack_endpoint
    }
  }

  skip_credentials_validation = var.localstack_endpoint != ""
  skip_metadata_api_check     = var.localstack_endpoint != ""
  skip_requesting_account_id  = var.localstack_endpoint != ""
  s3_use_path_style           = var.localstack_endpoint != ""
}
