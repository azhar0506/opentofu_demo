# -----------------------------------------------------------
# S3 Bucket - Lambda artifact storage
# -----------------------------------------------------------
resource "aws_s3_bucket" "artifacts" {
  bucket = "${var.prefix}-artifacts"

  tags = merge(var.common_tags, {
    Name    = "${var.prefix}-artifacts"
    Purpose = "lambda-artifacts"
  })
}

resource "aws_s3_bucket_versioning" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# -----------------------------------------------------------
# DynamoDB Table - Tasks
# -----------------------------------------------------------
resource "aws_dynamodb_table" "tasks" {
  name         = "${var.prefix}-tasks"
  billing_mode = var.dynamodb_billing_mode
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  # -----------------------------------------------------------
  # DEMO POINT: Want to add a GSI later? Add it here, run
  # `tofu plan` to see exactly what DynamoDB will update,
  # then `tofu apply`. With ClickOps you'd click through the
  # console and hope nothing breaks.
  # -----------------------------------------------------------
  point_in_time_recovery {
    enabled = true
  }

  # -----------------------------------------------------------
  # DEMO POINT: deletion_protection_enabled = true in prod means
  # you cannot accidentally `tofu destroy` the production table.
  # OpenTofu will error with a clear message. ClickOps? You'd
  # find out after the table is gone.
  # -----------------------------------------------------------
  deletion_protection_enabled = var.enable_deletion_protection

  tags = merge(var.common_tags, {
    Name = "${var.prefix}-tasks"
  })
}
