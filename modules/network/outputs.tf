# =============================================================================
# network モジュール - 出力値
# =============================================================================

output "vpc_id" {
  description = "VPC の ID"
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "VPC の CIDR ブロック"
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "パブリックサブネットの ID リスト"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "プライベートサブネットの ID リスト"
  value       = aws_subnet.private[*].id
}

output "vpce_bedrock_agent_runtime_id" {
  description = "Bedrock Agent Runtime VPC エンドポイントの ID（IAM 条件キーで使用）"
  value       = aws_vpc_endpoint.bedrock_agent_runtime.id
}

output "vpce_s3vectors_id" {
  description = "S3 Vectors VPC エンドポイントの ID"
  value       = aws_vpc_endpoint.s3vectors.id
}

output "vpce_s3_id" {
  description = "S3 Gateway VPC エンドポイントの ID"
  value       = aws_vpc_endpoint.s3.id
}

output "vpce_security_group_id" {
  description = "VPC エンドポイント用セキュリティグループの ID"
  value       = aws_security_group.vpce.id
}
