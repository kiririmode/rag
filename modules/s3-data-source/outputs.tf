# =============================================================================
# s3-data-source モジュール - 出力値
# =============================================================================

output "bucket_arn" {
  description = "S3 バケットの ARN（KB データソース設定で使用）"
  value       = aws_s3_bucket.this.arn
}

output "bucket_id" {
  description = "S3 バケットの ID（バケット名）"
  value       = aws_s3_bucket.this.id
}
