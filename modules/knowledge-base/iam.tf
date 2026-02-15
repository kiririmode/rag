# =============================================================================
# 現在の AWS アカウント情報取得
# =============================================================================
data "aws_caller_identity" "current" {}

# =============================================================================
# Bedrock Knowledge Base 実行ロール
# =============================================================================
# Bedrock サービスが KB 操作時に引き受けるロール。
# 埋め込みモデル呼び出し、S3 データソース読み取り、S3 Vectors 操作の
# 3 つの権限を付与する。
# =============================================================================
resource "aws_iam_role" "kb_execution" {
  name = "${var.name_prefix}-kb-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "bedrock.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })

  tags = {
    Name = "${var.name_prefix}-kb-execution-role"
  }
}

# =============================================================================
# ポリシー: 埋め込みモデル呼び出し権限
# =============================================================================
# Bedrock KB がドキュメントをベクトル化する際に Titan Embed Text V2 を呼び出す。
# =============================================================================
resource "aws_iam_role_policy" "kb_invoke_model" {
  name = "${var.name_prefix}-kb-invoke-model"
  role = aws_iam_role.kb_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "bedrock:InvokeModel"
        Resource = var.embedding_model_arn # Titan Embed Text V2 のみ許可
      }
    ]
  })
}

# =============================================================================
# ポリシー: S3 データソース読み取り権限
# =============================================================================
# KB がソースドキュメントを S3 バケットから読み取る際に使用する。
# =============================================================================
resource "aws_iam_role_policy" "kb_s3_read" {
  name = "${var.name_prefix}-kb-s3-read"
  role = aws_iam_role.kb_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject", # ドキュメントの取得
          "s3:ListBucket" # バケット内オブジェクトの一覧取得
        ]
        Resource = [
          var.s3_data_source_bucket_arn,       # バケットレベル（ListBucket 用）
          "${var.s3_data_source_bucket_arn}/*" # オブジェクトレベル（GetObject 用）
        ]
      }
    ]
  })
}

# =============================================================================
# ポリシー: S3 Vectors 操作権限
# =============================================================================
# KB がベクトルデータの書き込み・検索・削除を行う際に使用する。
# =============================================================================
resource "aws_iam_role_policy" "kb_s3vectors" {
  name = "${var.name_prefix}-kb-s3vectors"
  role = aws_iam_role.kb_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3vectors:CreateIndex",          # インデックス作成（初期セットアップ）
          "s3vectors:PutVectors",           # ベクトルの書き込み（インジェスション）
          "s3vectors:QueryVectors",         # ベクトルの検索（RAG クエリ）
          "s3vectors:GetVectors",           # ベクトルの取得
          "s3vectors:DeleteVectors",        # ベクトルの削除（再インジェスション時）
          "s3vectors:ListVectors",          # ベクトルの一覧
          "s3vectors:DescribeIndex",        # インデックス情報の取得
          "s3vectors:ListIndexes",          # インデックス一覧の取得
          "s3vectors:DescribeVectorBucket", # バケット情報の取得
          "s3vectors:ListVectorBuckets"     # バケット一覧の取得
        ]
        Resource = [
          var.s3vectors_bucket_arn,       # バケットレベル
          "${var.s3vectors_bucket_arn}/*" # インデックス・ベクトルレベル
        ]
      }
    ]
  })
}
