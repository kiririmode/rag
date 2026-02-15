# =============================================================================
# iam モジュール - 出力値
# =============================================================================

output "public_inference_role_arn" {
  description = "パブリック推論ロールの ARN（インターネット経由の直接推論用）"
  value       = aws_iam_role.public_inference.arn
}

output "public_inference_role_name" {
  description = "パブリック推論ロールの名前"
  value       = aws_iam_role.public_inference.name
}

output "private_rag_role_arn" {
  description = "プライベート RAG ロールの ARN（VPCe 経由の KB アクセス用）"
  value       = aws_iam_role.private_rag.arn
}

output "private_rag_role_name" {
  description = "プライベート RAG ロールの名前"
  value       = aws_iam_role.private_rag.name
}
