# =============================================================================
# VPC エンドポイント用セキュリティグループ
# =============================================================================
# Interface 型 VPC エンドポイント（Bedrock Agent Runtime, S3 Vectors）の ENI に
# 適用するセキュリティグループ。VPC 内からの HTTPS（443）通信のみを許可する。
# =============================================================================
resource "aws_security_group" "vpce" {
  name        = "${var.name_prefix}-vpce-sg"
  description = "Security group for VPC endpoints - Allow HTTPS from VPC CIDR only"
  vpc_id      = aws_vpc.this.id

  tags = {
    Name = "${var.name_prefix}-vpce-sg"
  }
}

# --- インバウンドルール: VPC CIDR からの HTTPS のみ ---
resource "aws_vpc_security_group_ingress_rule" "vpce_https" {
  security_group_id = aws_security_group.vpce.id
  description       = "Allow HTTPS traffic from VPC CIDR"

  cidr_ipv4   = var.vpc_cidr # VPC 内のリソースからのみアクセス可能
  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"
}

# --- アウトバウンドルール: 全て許可 ---
resource "aws_vpc_security_group_egress_rule" "vpce_all" {
  security_group_id = aws_security_group.vpce.id
  description       = "Allow all outbound traffic"

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = -1
  to_port     = -1
  ip_protocol = "-1"
}
