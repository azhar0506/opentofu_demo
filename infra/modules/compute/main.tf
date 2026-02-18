# -----------------------------------------------------------
# Package Lambda source into a zip using the archive provider.
# No external scripts needed - OpenTofu handles this natively.
# -----------------------------------------------------------
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.root}/../src/lambda"
  output_path = "${path.root}/../build/lambda.zip"
}

# Upload the zip to S3 (versioned, so we track every deployment)
resource "aws_s3_object" "lambda_artifact" {
  bucket = var.artifact_bucket
  key    = "lambda/handler-${data.archive_file.lambda_zip.output_md5}.zip"
  source = data.archive_file.lambda_zip.output_path
  etag   = data.archive_file.lambda_zip.output_md5

  tags = var.common_tags
}

# -----------------------------------------------------------
# IAM - Lambda Execution Role
# Least-privilege: only the permissions this function needs.
# -----------------------------------------------------------
resource "aws_iam_role" "lambda_exec" {
  name = "${var.prefix}-lambda-exec"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_vpc" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

resource "aws_iam_role_policy" "lambda_dynamodb" {
  name = "${var.prefix}-lambda-dynamodb"
  role = aws_iam_role.lambda_exec.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "dynamodb:GetItem",
        "dynamodb:PutItem",
        "dynamodb:DeleteItem",
        "dynamodb:Scan",
        "dynamodb:Query",
      ]
      Resource = [var.table_arn]
    }]
  })
}

# -----------------------------------------------------------
# Lambda Function
# -----------------------------------------------------------
resource "aws_lambda_function" "tasks_handler" {
  function_name = "${var.prefix}-tasks-handler"
  role          = aws_iam_role.lambda_exec.arn

  s3_bucket = var.artifact_bucket
  s3_key    = aws_s3_object.lambda_artifact.key

  runtime = "python3.11"
  handler = "handler.handler"

  # -----------------------------------------------------------
  # DEMO POINT: Change lambda_memory_mb in variables.tf or
  # tfvars, run `tofu plan` - you'll see exactly this resource
  # will be updated in-place. No downtime, no guessing.
  # -----------------------------------------------------------
  memory_size = var.lambda_memory_mb
  timeout     = var.lambda_timeout

  environment {
    variables = {
      TABLE_NAME = var.table_name
      # LocalStack 4.x auto-injects AWS_ENDPOINT_URL into Lambda containers,
      # so boto3 finds DynamoDB without any custom endpoint config.
      # On real AWS this variable is absent and boto3 uses the real endpoint.
    }
  }

  vpc_config {
    subnet_ids         = var.subnet_ids
    security_group_ids = [var.security_group_id]
  }

  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  tags = merge(var.common_tags, {
    Name = "${var.prefix}-tasks-handler"
  })

  depends_on = [
    aws_s3_object.lambda_artifact,
    aws_iam_role_policy_attachment.lambda_basic,
  ]
}

# -----------------------------------------------------------
# ECS - Cluster, Task Definition, Service
# Shows how container workloads live alongside serverless.
# NOTE: LocalStack Community creates these resources but does
# not actually run containers. Fully functional on real AWS
# or LocalStack Pro.
# -----------------------------------------------------------

# -----------------------------------------------------------
# DEMO POINT: enable_ecs = false skips all ECS resources.
# Set to false for LocalStack Community (ECS is Pro-only).
# Set to true for real AWS or LocalStack Pro - same code, zero changes.
# -----------------------------------------------------------

# IAM roles for ECS
resource "aws_iam_role" "ecs_task" {
  count = var.enable_ecs ? 1 : 0
  name  = "${var.prefix}-ecs-task"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })

  tags = var.common_tags
}

resource "aws_iam_role" "ecs_execution" {
  count = var.enable_ecs ? 1 : 0
  name  = "${var.prefix}-ecs-execution"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "ecs_execution_policy" {
  count      = var.enable_ecs ? 1 : 0
  role       = aws_iam_role.ecs_execution[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_ecs_cluster" "main" {
  count = var.enable_ecs ? 1 : 0
  name  = "${var.prefix}-cluster"

  tags = merge(var.common_tags, {
    Name = "${var.prefix}-cluster"
  })
}

resource "aws_ecs_task_definition" "worker" {
  count                    = var.enable_ecs ? 1 : 0
  family                   = "${var.prefix}-worker"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  task_role_arn            = aws_iam_role.ecs_task[0].arn
  execution_role_arn       = aws_iam_role.ecs_execution[0].arn

  container_definitions = jsonencode([{
    name      = "worker"
    image     = "public.ecr.aws/amazonlinux/amazonlinux:latest"
    essential = true
    command   = ["sh", "-c", "echo 'Worker running' && sleep infinity"]

    environment = [
      { name = "TABLE_NAME", value = var.table_name },
      { name = "AWS_REGION", value = var.aws_region },
    ]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = "/ecs/${var.prefix}-worker"
        "awslogs-region"        = var.aws_region
        "awslogs-stream-prefix" = "ecs"
      }
    }
  }])

  tags = var.common_tags
}

resource "aws_ecs_service" "worker" {
  count           = var.enable_ecs ? 1 : 0
  name            = "${var.prefix}-worker"
  cluster         = aws_ecs_cluster.main[0].id
  task_definition = aws_ecs_task_definition.worker[0].arn
  # -----------------------------------------------------------
  # DEMO POINT: dev sets this to 0 (no running tasks, saves cost).
  # test=1, prod=2 for high availability.
  # Same resource definition, different config per environment.
  # -----------------------------------------------------------
  desired_count   = var.ecs_desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.subnet_ids
    assign_public_ip = false
  }

  tags = var.common_tags
}
