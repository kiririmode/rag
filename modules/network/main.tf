# =============================================================================
# VPC
# =============================================================================
# RAG システム全体の基盤ネットワーク。
# DNS サポートとホスト名を有効にし、VPC エンドポイントの名前解決を可能にする。
# =============================================================================
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true # VPC 内 DNS 解決を有効化（VPCe の名前解決に必須）
  enable_dns_hostnames = true # EC2/ENI に DNS ホスト名を付与（VPCe プライベート DNS に必須）

  tags = {
    Name = "${var.name_prefix}-vpc"
  }
}

# =============================================================================
# アベイラビリティゾーン取得
# =============================================================================
# リージョン内の利用可能な AZ を動的に取得し、サブネット配置に使用する。
# =============================================================================
data "aws_availability_zones" "available" {
  state = "available"
}

# =============================================================================
# パブリックサブネット
# =============================================================================
# 将来のパブリック推論用コンピュートリソース配置先。
# IGW 経由でインターネットアクセスが可能。
# =============================================================================
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true # パブリック IP 自動割り当て（パブリックサブネット）

  tags = {
    Name = "${var.name_prefix}-public-${data.aws_availability_zones.available.names[count.index]}"
    Tier = "public"
  }
}

# =============================================================================
# プライベートサブネット
# =============================================================================
# VPC エンドポイントの ENI 配置先。
# インターネットアクセスなし（NAT Gateway 不要、コスト削減）。
# =============================================================================
resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)

  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "${var.name_prefix}-private-${data.aws_availability_zones.available.names[count.index]}"
    Tier = "private"
  }
}

# =============================================================================
# インターネットゲートウェイ
# =============================================================================
# パブリックサブネットからのインターネットアクセスを提供する。
# パブリック推論（InvokeModel）で使用。
# =============================================================================
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.name_prefix}-igw"
  }
}

# =============================================================================
# パブリックルートテーブル
# =============================================================================
# デフォルトルートを IGW に向け、パブリックサブネットに関連付ける。
# =============================================================================
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = {
    Name = "${var.name_prefix}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# =============================================================================
# プライベートルートテーブル
# =============================================================================
# デフォルトルートなし（インターネットアクセス不要）。
# VPC エンドポイント経由のみで AWS サービスにアクセスする。
# =============================================================================
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.name_prefix}-private-rt"
  }
}

resource "aws_route_table_association" "private" {
  count = length(aws_subnet.private)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
