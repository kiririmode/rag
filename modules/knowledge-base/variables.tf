# =============================================================================
# knowledge-base モジュール - 入力変数
# =============================================================================

variable "name_prefix" {
  description = "リソース名のプレフィックス（例: rag-prod）"
  type        = string
}

variable "embedding_model_arn" {
  description = "埋め込みモデルの ARN（例: arn:aws:bedrock:ap-northeast-1::foundation-model/amazon.titan-embed-text-v2:0）"
  type        = string
}

variable "embedding_dimensions" {
  description = "埋め込みベクトルの次元数"
  type        = number
  default     = 1024
}

variable "s3_data_source_bucket_arn" {
  description = "RAG ソースドキュメント用 S3 バケットの ARN"
  type        = string
}

variable "s3vectors_index_arn" {
  description = "S3 Vectors インデックスの ARN"
  type        = string
}

variable "s3vectors_bucket_arn" {
  description = "S3 Vectors バケットの ARN（バケットポリシー設定用）"
  type        = string
}

variable "vpce_s3vectors_id" {
  description = "S3 Vectors VPC エンドポイントの ID（バケットポリシー条件で使用）"
  type        = string
}
