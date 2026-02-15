# =============================================================================
# 環境変数定義
# =============================================================================

variable "project" {
  description = "プロジェクト名（リソース命名に使用）"
  type        = string
  default     = "rag"
}

variable "environment" {
  description = "環境名（prod / dev）"
  type        = string
  default     = "prod"
}

variable "region" {
  description = "AWSリージョン"
  type        = string
  default     = "ap-northeast-1"
}

# --- ネットワーク設定 ---

variable "vpc_cidr" {
  description = "VPC の CIDR ブロック"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "パブリックサブネットの CIDR ブロック（2 AZ 分）"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "プライベートサブネットの CIDR ブロック（2 AZ 分）"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

# --- Bedrock 設定 ---

variable "embedding_model_id" {
  description = "埋め込みモデルの ID（Amazon Titan Embed Text V2）"
  type        = string
  default     = "amazon.titan-embed-text-v2:0"
}

variable "embedding_dimensions" {
  description = "埋め込みベクトルの次元数"
  type        = number
  default     = 1024
}
