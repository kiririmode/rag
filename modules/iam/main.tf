# =============================================================================
# 現在の AWS アカウント情報取得
# =============================================================================
data "aws_caller_identity" "current" {}

# =============================================================================
# パブリック推論ロール（RolePublicInference）
# =============================================================================
# インターネット経由での Bedrock InvokeModel（直接推論）を許可するロール。
# KB 関連の API は明示的に Deny し、RAG 経路へのアクセスを防止する。
# コンピュートリソース（EC2, Lambda 等）がこのロールを引き受けて使用する。
# =============================================================================
resource "aws_iam_role" "public_inference" {
  name = "${var.name_prefix}-public-inference-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "${var.name_prefix}-public-inference-role"
  }
}

# --- パブリック推論: Allow ポリシー ---
# Bedrock の直接推論 API を全モデルに対して許可する。
resource "aws_iam_role_policy" "public_inference_allow" {
  name = "${var.name_prefix}-public-inference-allow"
  role = aws_iam_role.public_inference.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",                  # 同期推論
          "bedrock:InvokeModelWithResponseStream" # ストリーミング推論
        ]
        Resource = "*" # 全基盤モデルに対して許可
      }
    ]
  })
}

# --- パブリック推論: Deny ポリシー ---
# KB 関連の API を明示的に Deny し、RAG 経路へのアクセスを遮断する。
resource "aws_iam_role_policy" "public_inference_deny_kb" {
  name = "${var.name_prefix}-public-inference-deny-kb"
  role = aws_iam_role.public_inference.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Deny"
        Action = [
          "bedrock:Retrieve",            # KB からのドキュメント検索
          "bedrock:RetrieveAndGenerate", # KB 検索 + 応答生成
          "bedrock-agent-runtime:*"      # Agent Runtime 全 API
        ]
        Resource = "*"
      }
    ]
  })
}

# =============================================================================
# プライベート RAG ロール（RolePrivateRAG）
# =============================================================================
# VPC エンドポイント経由でのみ KB API を呼び出せるロール。
# aws:SourceVpce 条件により、インターネット経由のアクセスを防止する。
# VPC 内のコンピュートリソースがこのロールを引き受けて使用する。
# =============================================================================
resource "aws_iam_role" "private_rag" {
  name = "${var.name_prefix}-private-rag-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "${var.name_prefix}-private-rag-role"
  }
}

# --- プライベート RAG: KB API 許可ポリシー ---
# VPCe 経由でのみ KB の Retrieve / RetrieveAndGenerate を許可する。
resource "aws_iam_role_policy" "private_rag_kb" {
  name = "${var.name_prefix}-private-rag-kb"
  role = aws_iam_role.private_rag.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:Retrieve",           # KB からのドキュメント検索
          "bedrock:RetrieveAndGenerate" # KB 検索 + 応答生成
        ]
        Resource = var.knowledge_base_arn # 特定の KB のみに制限
        Condition = {
          StringEquals = {
            "aws:SourceVpce" = var.vpce_bedrock_agent_runtime_id # VPCe 経由のみ
          }
        }
      }
    ]
  })
}

# --- プライベート RAG: 推論 API 許可ポリシー ---
# RAG 応答生成時に Bedrock モデルを呼び出すための権限（VPCe 条件付き）。
resource "aws_iam_role_policy" "private_rag_invoke" {
  name = "${var.name_prefix}-private-rag-invoke"
  role = aws_iam_role.private_rag.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "bedrock:InvokeModel" # RAG 応答生成用の推論
        Resource = "*"                   # 全基盤モデル（応答生成モデル選択の柔軟性確保）
        Condition = {
          StringEquals = {
            "aws:SourceVpce" = var.vpce_bedrock_agent_runtime_id # VPCe 経由のみ
          }
        }
      }
    ]
  })
}
