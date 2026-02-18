variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "aws_access_key" {
  description = "AWS access key (use 'test' for LocalStack)"
  type        = string
  default     = "test"
}

variable "aws_secret_key" {
  description = "AWS secret key (use 'test' for LocalStack)"
  type        = string
  default     = "test"
  sensitive   = true
}

# -----------------------------------------------------------
# DEMO POINT: This single variable switches the entire
# deployment target between LocalStack and real AWS.
# Set to "" in prod.tfvars to deploy to a real AWS account.
# -----------------------------------------------------------
variable "localstack_endpoint" {
  description = "LocalStack gateway URL. Set to empty string for real AWS."
  type        = string
  default     = "http://localhost:4566"
}

variable "environment" {
  description = "Deployment environment (local, staging, prod)"
  type        = string
  default     = "local"
}

variable "project_name" {
  description = "Project name used to prefix all resources"
  type        = string
  default     = "taskmanager"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "lambda_memory_mb" {
  description = "Memory allocated to the Lambda function in MB"
  type        = number
  default     = 256
}

variable "dynamodb_billing_mode" {
  description = "DynamoDB billing mode: PAY_PER_REQUEST or PROVISIONED"
  type        = string
  default     = "PAY_PER_REQUEST"
}

# -----------------------------------------------------------
# Per-environment scaling variables
# These are the levers that change between dev / test / prod.
# The MODULE CODE never changes - only these values do.
# -----------------------------------------------------------

variable "enable_ecs" {
  description = "Deploy ECS resources (requires LocalStack Pro or real AWS)"
  type        = bool
  default     = false
}

variable "ecs_desired_count" {
  description = "Number of ECS task instances to run (0 = disabled for dev)"
  type        = number
  default     = 1
}

variable "enable_deletion_protection" {
  description = "Enable DynamoDB deletion protection (should be true in prod)"
  type        = bool
  default     = false
}

variable "lambda_timeout" {
  description = "Lambda function timeout in seconds"
  type        = number
  default     = 30
}
