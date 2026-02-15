# =============================================================================
# Bedrock Knowledge Base
# =============================================================================
# S3 Vectors をベクトルストアとして使用する Bedrock Knowledge Base。
# Amazon Titan Embed Text V2（1024 次元）で埋め込みを生成し、
# S3 Vectors インデックスに格納する。
# =============================================================================
resource "aws_bedrockagent_knowledge_base" "this" {
  name     = "${var.name_prefix}-kb"
  role_arn = aws_iam_role.kb_execution.arn

  knowledge_base_configuration {
    type = "VECTOR"

    vector_knowledge_base_configuration {
      embedding_model_arn = var.embedding_model_arn # Titan Embed Text V2

      embedding_model_configuration {
        bedrock_embedding_model_configuration {
          dimensions          = var.embedding_dimensions # 1024 次元
          embedding_data_type = "FLOAT32"                # float32 精度
        }
      }
    }
  }

  storage_configuration {
    type = "S3_VECTORS"

    s3_vectors_configuration {
      index_arn = var.s3vectors_index_arn # S3 Vectors インデックスを指定
    }
  }

  tags = {
    Name = "${var.name_prefix}-kb"
  }
}

# =============================================================================
# Bedrock データソース
# =============================================================================
# S3 バケット内のドキュメントを KB のデータソースとして接続する。
# 固定サイズチャンキング（512 トークン、20% オーバーラップ）で
# ドキュメントを分割してベクトル化する。
# =============================================================================
resource "aws_bedrockagent_data_source" "this" {
  knowledge_base_id = aws_bedrockagent_knowledge_base.this.id
  name              = "${var.name_prefix}-data-source"

  data_source_configuration {
    type = "S3"

    s3_configuration {
      bucket_arn = var.s3_data_source_bucket_arn # ソースドキュメント用 S3 バケット
    }
  }

  data_deletion_policy = "DELETE" # データソース削除時にベクトルも削除

  vector_ingestion_configuration {
    chunking_configuration {
      chunking_strategy = "FIXED_SIZE"

      fixed_size_chunking_configuration {
        max_tokens         = 512 # 1チャンクの最大トークン数
        overlap_percentage = 20  # チャンク間のオーバーラップ率（文脈の連続性確保）
      }
    }
  }

}

# =============================================================================
# S3 Vectors バケットポリシー
# =============================================================================
# KB 実行ロールからのアクセスのみを許可し、
# VPC エンドポイント経由のアクセスを条件付きで強制する。
# このポリシーにより、インターネット経由のベクトルデータアクセスを防止する。
# =============================================================================
resource "aws_s3vectors_vector_bucket_policy" "this" {
  vector_bucket_arn = var.s3vectors_bucket_arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowKBExecutionRole"
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_role.kb_execution.arn
        }
        Action = [
          "s3vectors:PutVectors",
          "s3vectors:QueryVectors",
          "s3vectors:GetVectors",
          "s3vectors:DeleteVectors",
          "s3vectors:ListVectors",
          "s3vectors:DescribeIndex",
          "s3vectors:ListIndexes",
          "s3vectors:DescribeVectorBucket"
        ]
        Resource = [
          var.s3vectors_bucket_arn,
          "${var.s3vectors_bucket_arn}/*"
        ]
        Condition = {
          StringEquals = {
            "aws:SourceVpce" = var.vpce_s3vectors_id # VPCe 経由のみ許可
          }
        }
      }
    ]
  })
}
