# =============================================================================
# モジュール呼び出し（envs/prod）
# =============================================================================
# 全モジュールを結合し、二経路 Bedrock RAG アーキテクチャを構築する。
#
# 依存関係:
#   network, s3-data-source, s3-vectors → knowledge-base → iam
# =============================================================================

# =============================================================================
# ネットワークモジュール
# =============================================================================
# VPC、サブネット、VPC エンドポイント、セキュリティグループを構築する。
# 他の全モジュールの基盤となるネットワークインフラ。
# =============================================================================
module "network" {
  source = "../../modules/network"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  region               = var.region
}

# =============================================================================
# S3 データソースモジュール
# =============================================================================
# RAG のソースドキュメント（PDF, テキスト等）を格納する S3 バケットを構築する。
# =============================================================================
module "s3_data_source" {
  source = "../../modules/s3-data-source"

  name_prefix = local.name_prefix
}

# =============================================================================
# S3 Vectors モジュール
# =============================================================================
# ベクトルデータの格納先となる S3 Vectors バケットとインデックスを構築する。
# バケットポリシーは knowledge-base モジュールで設定する。
# =============================================================================
module "s3_vectors" {
  source = "../../modules/s3-vectors"

  name_prefix          = local.name_prefix
  embedding_dimensions = var.embedding_dimensions
}

# =============================================================================
# Knowledge Base モジュール
# =============================================================================
# Bedrock Knowledge Base、データソース、実行ロール、S3 Vectors バケットポリシーを構築する。
# network、s3-data-source、s3-vectors の各モジュールに依存する。
# =============================================================================
module "knowledge_base" {
  source = "../../modules/knowledge-base"

  name_prefix                   = local.name_prefix
  embedding_model_arn           = local.embedding_model_arn
  embedding_dimensions          = var.embedding_dimensions
  s3_data_source_bucket_arn     = module.s3_data_source.bucket_arn
  s3vectors_index_arn           = module.s3_vectors.index_arn
  s3vectors_bucket_arn          = module.s3_vectors.vector_bucket_arn
  s3vectors_bucket_name         = module.s3_vectors.vector_bucket_name
  vpce_s3vectors_id             = module.network.vpce_s3vectors_id
  vpce_bedrock_agent_runtime_id = module.network.vpce_bedrock_agent_runtime_id
}

# =============================================================================
# IAM モジュール
# =============================================================================
# アプリケーション用の IAM ロールを構築する。
# - パブリック推論ロール: インターネット経由の直接推論（KB API は Deny）
# - プライベート RAG ロール: VPCe 経由のみで KB API を許可
# =============================================================================
module "iam" {
  source = "../../modules/iam"

  name_prefix                   = local.name_prefix
  knowledge_base_arn            = module.knowledge_base.knowledge_base_arn
  vpce_bedrock_agent_runtime_id = module.network.vpce_bedrock_agent_runtime_id
}
