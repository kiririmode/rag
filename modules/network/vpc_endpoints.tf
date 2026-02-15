# =============================================================================
# VPC エンドポイント: Bedrock Agent Runtime（Interface 型）
# =============================================================================
# Knowledge Bases API（Retrieve, RetrieveAndGenerate）へのアクセスを提供する。
# プライベート DNS を有効にし、VPC 内から標準エンドポイント名で到達可能にする。
# =============================================================================
resource "aws_vpc_endpoint" "bedrock_agent_runtime" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${var.region}.bedrock-agent-runtime"
  vpc_endpoint_type = "Interface"

  subnet_ids          = aws_subnet.private[*].id     # プライベートサブネットに ENI を配置
  security_group_ids  = [aws_security_group.vpce.id] # VPC 内 HTTPS のみ許可
  private_dns_enabled = true                         # プライベート DNS で標準名を解決

  tags = {
    Name = "${var.name_prefix}-vpce-bedrock-agent-runtime"
  }
}

# =============================================================================
# VPC エンドポイント: S3 Vectors（Interface 型）
# =============================================================================
# S3 Vectors API へのアクセスを提供する。
# Bedrock KB が S3 Vectors にベクトルデータを読み書きする際に使用する。
# =============================================================================
resource "aws_vpc_endpoint" "s3vectors" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${var.region}.s3vectors"
  vpc_endpoint_type = "Interface"

  subnet_ids          = aws_subnet.private[*].id     # プライベートサブネットに ENI を配置
  security_group_ids  = [aws_security_group.vpce.id] # VPC 内 HTTPS のみ許可
  private_dns_enabled = true                         # プライベート DNS で標準名を解決

  tags = {
    Name = "${var.name_prefix}-vpce-s3vectors"
  }
}

# =============================================================================
# VPC エンドポイント: S3（Gateway 型）
# =============================================================================
# ソースドキュメント用 S3 バケットへのアクセスを提供する。
# Gateway 型は無料で、プライベートサブネットのルートテーブルに自動追加される。
# =============================================================================
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${var.region}.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = [aws_route_table.private.id] # プライベートルートテーブルに経路追加

  tags = {
    Name = "${var.name_prefix}-vpce-s3"
  }
}
