# =============================================================================
# Terraform State Backend設定（Dev環境）
# =============================================================================
# Terraform 1.10以降ではS3ネイティブロック機能（use_lockfile = true）により、
# 従来必要だったDynamoDBテーブルが不要になりました。
#
# セットアップ手順:
#   1. スクリプト実行: ./scripts/setup-backend.sh dev
#   2. S3バケットの自動作成: visualization-otel-tfstate-dev
#   3. terraform init でバックエンド初期化
#
# バケット設定:
#   - バージョニング: 有効（state履歴管理）
#   - 暗号化: AES256（サーバーサイド暗号化）
#   - パブリックアクセス: ブロック（セキュリティ確保）
#   - ライフサイクル: 90日後に古いバージョン削除（コスト削減）
# =============================================================================
terraform {
  backend "s3" {
    bucket       = "rag-tfstate-prod"       # Prod環境用tfstateバケット（scripts/setup-backend.shで作成）
    key          = "prod/terraform.tfstate" # state格納パス（環境別に分離）
    region       = "ap-northeast-1"         # 東京リージョン（低レイテンシ）
    encrypt      = true                     # サーバーサイド暗号化（AES256）
    use_lockfile = true                     # S3ネイティブブロック機能（Terraform 1.10+、DynamoDB不要）
  }
}
