variable "prefix" {
  description = "Resource name prefix"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "lambda_memory_mb" {
  description = "Lambda memory in MB"
  type        = number
  default     = 256
}

variable "table_name" {
  description = "DynamoDB table name"
  type        = string
}

variable "table_arn" {
  description = "DynamoDB table ARN"
  type        = string
}

variable "artifact_bucket" {
  description = "S3 bucket name for Lambda artifacts"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs for Lambda VPC config"
  type        = list(string)
}

variable "security_group_id" {
  description = "Security group ID for Lambda"
  type        = string
}

variable "localstack_endpoint" {
  description = "LocalStack endpoint URL (empty for real AWS)"
  type        = string
  default     = ""
}

variable "enable_ecs" {
  description = "Whether to create ECS resources (false for LocalStack Community, true for real AWS)"
  type        = bool
  default     = false
}

variable "ecs_desired_count" {
  description = "Number of ECS task instances (0 = don't run tasks, useful for dev)"
  type        = number
  default     = 1
}

variable "lambda_timeout" {
  description = "Lambda timeout in seconds"
  type        = number
  default     = 30
}

variable "common_tags" {
  description = "Tags applied to all resources"
  type        = map(string)
  default     = {}
}
