output "lambda_arn" {
  value = aws_lambda_function.tasks_handler.arn
}

output "lambda_invoke_arn" {
  value = aws_lambda_function.tasks_handler.invoke_arn
}

output "lambda_function_name" {
  value = aws_lambda_function.tasks_handler.function_name
}

output "ecs_cluster_name" {
  value = var.enable_ecs ? aws_ecs_cluster.main[0].name : "(ECS disabled for LocalStack Community)"
}

output "ecs_cluster_arn" {
  value = var.enable_ecs ? aws_ecs_cluster.main[0].arn : ""
}
