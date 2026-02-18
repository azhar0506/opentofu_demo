# -----------------------------------------------------------
# API Gateway REST API (v1)
# LocalStack Community supports v1. v2 (HTTP API) is Pro-only.
# Functionally equivalent for this demo.
# -----------------------------------------------------------
resource "aws_api_gateway_rest_api" "tasks" {
  name        = "${var.prefix}-api"
  description = "Task Manager API"

  tags = merge(var.common_tags, {
    Name = "${var.prefix}-api"
  })
}

# -----------------------------------------------------------
# Resources (URL path segments)
# /tasks
# /tasks/{id}
# -----------------------------------------------------------
resource "aws_api_gateway_resource" "tasks" {
  rest_api_id = aws_api_gateway_rest_api.tasks.id
  parent_id   = aws_api_gateway_rest_api.tasks.root_resource_id
  path_part   = "tasks"
}

resource "aws_api_gateway_resource" "task_id" {
  rest_api_id = aws_api_gateway_rest_api.tasks.id
  parent_id   = aws_api_gateway_resource.tasks.id
  path_part   = "{id}"
}

# -----------------------------------------------------------
# Methods + Lambda integrations
# Each route is explicit and version-controlled.
# Adding a new route = one entry in this map + tofu plan + apply.
# -----------------------------------------------------------
locals {
  routes = {
    list_tasks  = { resource_id = aws_api_gateway_resource.tasks.id,   method = "GET"    }
    create_task = { resource_id = aws_api_gateway_resource.tasks.id,   method = "POST"   }
    get_task    = { resource_id = aws_api_gateway_resource.task_id.id, method = "GET"    }
    delete_task = { resource_id = aws_api_gateway_resource.task_id.id, method = "DELETE" }
  }
}

resource "aws_api_gateway_method" "routes" {
  for_each = local.routes

  rest_api_id   = aws_api_gateway_rest_api.tasks.id
  resource_id   = each.value.resource_id
  http_method   = each.value.method
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "routes" {
  for_each = local.routes

  rest_api_id             = aws_api_gateway_rest_api.tasks.id
  resource_id             = each.value.resource_id
  http_method             = aws_api_gateway_method.routes[each.key].http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = var.lambda_invoke_arn
}

# -----------------------------------------------------------
# Deployment + Stage
# -----------------------------------------------------------
resource "aws_api_gateway_deployment" "tasks" {
  rest_api_id = aws_api_gateway_rest_api.tasks.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_method.routes,
      aws_api_gateway_integration.routes,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [aws_api_gateway_integration.routes]
}

resource "aws_api_gateway_stage" "default" {
  deployment_id = aws_api_gateway_deployment.tasks.id
  rest_api_id   = aws_api_gateway_rest_api.tasks.id
  stage_name    = var.environment

  tags = var.common_tags
}

resource "aws_lambda_permission" "api_gateway" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = var.lambda_arn
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.tasks.execution_arn}/*/*"
}
