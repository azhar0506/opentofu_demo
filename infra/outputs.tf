output "api_endpoint" {
  description = "Base URL for the Task Manager API"
  value       = module.api.api_endpoint
}

output "lambda_function_name" {
  description = "Lambda function name"
  value       = module.compute.lambda_function_name
}

output "artifact_bucket_name" {
  description = "S3 bucket used for Lambda artifacts"
  value       = module.storage.artifact_bucket_name
}

output "tasks_table_name" {
  description = "DynamoDB table name"
  value       = module.storage.tasks_table_name
}

# -----------------------------------------------------------
# DEMO POINT: Run `tofu output` after apply to get all
# connection details. No clicking around the AWS console.
# Run `tofu output -json` to pipe into other scripts.
# -----------------------------------------------------------
output "curl_example" {
  description = "Example curl command to test the API"
  value       = "curl -s ${module.api.api_endpoint}/tasks | jq"
}
