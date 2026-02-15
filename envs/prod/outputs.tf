# =============================================================================
# 出力値（envs/prod）
# =============================================================================

# --- ネットワーク ---

output "vpc_id" {
  description = "VPC の ID"
  value       = module.network.vpc_id
}

output "vpce_bedrock_agent_runtime_id" {
  description = "Bedrock Agent Runtime VPC エンドポイントの ID"
  value       = module.network.vpce_bedrock_agent_runtime_id
}

output "vpce_s3vectors_id" {
  description = "S3 Vectors VPC エンドポイントの ID"
  value       = module.network.vpce_s3vectors_id
}

# --- S3 データソース ---

output "data_source_bucket_arn" {
  description = "ソースドキュメント用 S3 バケットの ARN"
  value       = module.s3_data_source.bucket_arn
}

# --- S3 Vectors ---

output "vector_bucket_arn" {
  description = "S3 Vectors バケットの ARN"
  value       = module.s3_vectors.vector_bucket_arn
}

output "vector_index_arn" {
  description = "S3 Vectors インデックスの ARN"
  value       = module.s3_vectors.index_arn
}

# --- Knowledge Base ---

output "knowledge_base_id" {
  description = "Bedrock Knowledge Base の ID"
  value       = module.knowledge_base.knowledge_base_id
}

output "knowledge_base_arn" {
  description = "Bedrock Knowledge Base の ARN"
  value       = module.knowledge_base.knowledge_base_arn
}

# --- IAM ロール ---

output "public_inference_role_arn" {
  description = "パブリック推論ロールの ARN"
  value       = module.iam.public_inference_role_arn
}

output "private_rag_role_arn" {
  description = "プライベート RAG ロールの ARN"
  value       = module.iam.private_rag_role_arn
}
