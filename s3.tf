# Versioning
resource "aws_s3_bucket_versioning" "tera" {
  bucket = aws_s3_bucket.tera-bucket.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Encryption (SSE-S3)
resource "aws_s3_bucket_server_side_encryption_configuration" "tera" {
  bucket = aws_s3_bucket.tera-bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Public access protection
resource "aws_s3_bucket_public_access_block" "tera" {
  bucket = aws_s3_bucket.tera-bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
