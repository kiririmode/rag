# =============================================================================
# s3-vectors モジュール - 入力変数
# =============================================================================

variable "name_prefix" {
  description = "リソース名のプレフィックス（例: rag-prod）"
  type        = string
}

variable "embedding_dimensions" {
  description = "埋め込みベクトルの次元数（Titan Embed Text V2 は 1024）"
  type        = number
  default     = 1024
}
