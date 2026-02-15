# =============================================================================
# iam モジュール - 入力変数
# =============================================================================

variable "name_prefix" {
  description = "リソース名のプレフィックス（例: rag-prod）"
  type        = string
}

variable "knowledge_base_arn" {
  description = "Bedrock Knowledge Base の ARN（RAG ロールの権限制限に使用）"
  type        = string
}

variable "vpce_bedrock_agent_runtime_id" {
  description = "Bedrock Agent Runtime VPC エンドポイントの ID（VPCe 条件キーで使用）"
  type        = string
}
