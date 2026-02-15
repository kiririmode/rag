# =============================================================================
# s3-vectors モジュール - 出力値
# =============================================================================

output "vector_bucket_name" {
  description = "S3 Vectors バケット名"
  value       = aws_s3vectors_vector_bucket.this.vector_bucket_name
}

output "vector_bucket_arn" {
  description = "S3 Vectors バケットの ARN（バケットポリシー設定で使用）"
  value       = aws_s3vectors_vector_bucket.this.vector_bucket_arn
}

output "index_name" {
  description = "S3 Vectors インデックス名"
  value       = aws_s3vectors_index.this.index_name
}

output "index_arn" {
  description = "S3 Vectors インデックスの ARN（KB 設定で使用）"
  value       = aws_s3vectors_index.this.index_arn
}
