# =============================================================================
# network モジュール - 入力変数
# =============================================================================

variable "name_prefix" {
  description = "リソース名のプレフィックス（例: rag-prod）"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC の CIDR ブロック"
  type        = string
}

variable "public_subnet_cidrs" {
  description = "パブリックサブネットの CIDR ブロック（2 AZ 分）"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "プライベートサブネットの CIDR ブロック（2 AZ 分）"
  type        = list(string)
}

variable "region" {
  description = "AWS リージョン"
  type        = string
}
