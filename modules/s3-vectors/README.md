# S3 Vectors モジュール

## 概要

RAG のベクトルデータを格納する S3 Vectors バケットとインデックスを構築するモジュール。Bedrock Knowledge Bases が埋め込みベクトルの書き込み・検索に使用するベクトルストアを提供する。

## アーキテクチャ

```mermaid
graph TB
    subgraph ModuleName["🔧 本モジュール（modules/s3-vectors）の構築範囲"]
        VB["S3 Vectors<br/>ベクトルバケット<br/>{prefix}-vectors"]
        IDX["S3 Vectors<br/>インデックス<br/>{prefix}-index<br/>1024次元 / cosine"]
    end

    subgraph ExternalDep["外部リソース（modules/knowledge-base で構築）"]
        BP["バケットポリシー"]
        KB["Bedrock<br/>Knowledge Base"]
    end

    VB --> IDX
    BP -->|vector_bucket_arn| VB
    KB -->|index_arn| IDX

    style ModuleName fill:#ffe6e6,stroke:#d32f2f,stroke-width:4px,stroke-dasharray: 5 5
    style ExternalDep fill:#f5f5f5,stroke:#666,stroke-width:2px
```

## 主な機能

- **S3 Vectors バケット**: ベクトルデータのコンテナ
- **S3 Vectors インデックス**: 1024 次元、float32、cosine 距離メトリクスのベクトルインデックス

## 使用方法

### 基本的な使用例

```hcl
module "s3_vectors" {
  source = "../../modules/s3-vectors"

  name_prefix          = "rag-prod"
  embedding_dimensions = 1024
}
```

## 入力変数

| 変数名                 | 説明                                                    | 型       | デフォルト値 | 必須 |
| ---------------------- | ------------------------------------------------------- | -------- | ------------ | ---- |
| `name_prefix`          | リソース名のプレフィックス（例: rag-prod）              | `string` | -            | Yes  |
| `embedding_dimensions` | 埋め込みベクトルの次元数（Titan Embed Text V2 は 1024） | `number` | `1024`       | No   |

## 出力値

| 出力名               | 説明                                                    |
| -------------------- | ------------------------------------------------------- |
| `vector_bucket_name` | S3 Vectors バケット名                                   |
| `vector_bucket_arn`  | S3 Vectors バケットの ARN（バケットポリシー設定で使用） |
| `index_name`         | S3 Vectors インデックス名                               |
| `index_arn`          | S3 Vectors インデックスの ARN（KB 設定で使用）          |

## 技術仕様

- **ベクトルバケット名**: `{name_prefix}-vectors`
- **インデックス名**: `{name_prefix}-index`
- **次元数**: 1024（Amazon Titan Embed Text V2 に準拠）
- **データ型**: `float32`
- **距離メトリクス**: `cosine`（コサイン類似度）

## 注意事項

- バケットポリシーは循環依存を避けるため knowledge-base モジュールで設定する
- インデックスの次元数は埋め込みモデルの出力次元数と一致させる必要がある
- S3 Vectors のリソースは作成後に変更不可（immutable）。変更する場合は再作成が必要

## 参考資料

- [Amazon S3 Vectors ドキュメント](https://docs.aws.amazon.com/AmazonS3/latest/userguide/s3-vectors.html)
- [Bedrock KB with S3 Vectors](https://docs.aws.amazon.com/bedrock/latest/userguide/knowledge-base-setup-s3vectors.html)
