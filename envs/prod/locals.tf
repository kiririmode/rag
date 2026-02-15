# =============================================================================
# ローカル変数定義
# =============================================================================
# 共通のリソース命名プレフィックスとタグを定義する。
# =============================================================================
locals {
  # リソース名のプレフィックス（{project}-{environment}）
  name_prefix = "${var.project}-${var.environment}"

  # 全リソースに付与する共通タグ
  common_tags = {
    Environment = var.environment
    Project     = var.project
    ManagedBy   = "terraform"
  }

  # 埋め込みモデルの ARN
  embedding_model_arn = "arn:aws:bedrock:${var.region}::foundation-model/${var.embedding_model_id}"
}
