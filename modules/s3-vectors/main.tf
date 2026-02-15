# =============================================================================
# S3 Vectors ベクトルバケット
# =============================================================================
# RAG のベクトルデータを格納する S3 Vectors バケット。
# Bedrock Knowledge Bases が埋め込みベクトルの書き込み・検索に使用する。
# バケットポリシーは knowledge-base モジュールで設定する（循環依存回避）。
# =============================================================================
resource "aws_s3vectors_vector_bucket" "this" {
  vector_bucket_name = "${var.name_prefix}-vectors"
}

# =============================================================================
# S3 Vectors インデックス
# =============================================================================
# ベクトル検索用のインデックス。
# Amazon Titan Embed Text V2 に合わせて 1024 次元、cosine 距離メトリクスを使用する。
# =============================================================================
resource "aws_s3vectors_index" "this" {
  vector_bucket_name = aws_s3vectors_vector_bucket.this.vector_bucket_name
  index_name         = "${var.name_prefix}-index"

  data_type       = "float32"                # 浮動小数点精度（標準的な埋め込みベクトル用）
  dimension       = var.embedding_dimensions # 1024 次元（Titan Embed Text V2）
  distance_metric = "cosine"                 # コサイン類似度（テキスト埋め込みの標準メトリクス）
}
