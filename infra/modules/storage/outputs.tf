output "artifact_bucket_name" {
  value = aws_s3_bucket.artifacts.id
}

output "artifact_bucket_arn" {
  value = aws_s3_bucket.artifacts.arn
}

output "tasks_table_name" {
  value = aws_dynamodb_table.tasks.name
}

output "tasks_table_arn" {
  value = aws_dynamodb_table.tasks.arn
}
