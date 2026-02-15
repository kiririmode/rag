# =============================================================================
# knowledge-base モジュール - 出力値
# =============================================================================

output "knowledge_base_id" {
  description = "Bedrock Knowledge Base の ID"
  value       = aws_bedrockagent_knowledge_base.this.id
}

output "knowledge_base_arn" {
  description = "Bedrock Knowledge Base の ARN（IAM ポリシーで使用）"
  value       = aws_bedrockagent_knowledge_base.this.arn
}

output "data_source_id" {
  description = "データソースの ID"
  value       = aws_bedrockagent_data_source.this.data_source_id
}

output "kb_execution_role_arn" {
  description = "KB 実行ロールの ARN"
  value       = aws_iam_role.kb_execution.arn
}
