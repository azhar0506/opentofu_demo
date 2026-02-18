output "api_endpoint" {
  description = "Base URL of the REST API (LocalStack path-style)"
  # REST API v1 on LocalStack: http://localhost:4566/restapis/{id}/{stage}/_user_request_
  value = "http://localhost:4566/restapis/${aws_api_gateway_rest_api.tasks.id}/${aws_api_gateway_stage.default.stage_name}/_user_request_"
}

output "api_id" {
  value = aws_api_gateway_rest_api.tasks.id
}

output "stage_name" {
  value = aws_api_gateway_stage.default.stage_name
}
