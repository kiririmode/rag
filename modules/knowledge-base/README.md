# Knowledge Base モジュール

## 概要

Amazon Bedrock Knowledge Base、データソース、KB 実行ロール、および S3 Vectors バケットポリシーを構築するモジュール。S3 上のドキュメントをベクトル化し、S3 Vectors に格納することで RAG（Retrieval-Augmented Generation）を実現する。

## アーキテクチャ

```mermaid
graph TB
    subgraph ModuleName["🔧 本モジュール（modules/knowledge-base）の構築範囲"]
        Role["KB 実行ロール<br/>bedrock.amazonaws.com 信頼"]
        KB["Bedrock<br/>Knowledge Base<br/>S3_VECTORS ストレージ"]
        DS["データソース<br/>S3 / FIXED_SIZE チャンキング"]
        BP["S3 Vectors<br/>バケットポリシー"]

        Policy1["ポリシー:<br/>InvokeModel"]
        Policy2["ポリシー:<br/>S3 読み取り"]
        Policy3["ポリシー:<br/>S3 Vectors 操作"]
    end

    subgraph ExtNet["外部リソース（modules/network で構築）"]
        VPCe["VPC エンドポイント"]
    end

    subgraph ExtS3["外部リソース（modules/s3-data-source で構築）"]
        S3Bucket["S3 バケット<br/>ソースドキュメント"]
    end

    subgraph ExtVec["外部リソース（modules/s3-vectors で構築）"]
        VecBucket["S3 Vectors<br/>バケット"]
        VecIndex["S3 Vectors<br/>インデックス"]
    end

    Role --> Policy1
    Role --> Policy2
    Role --> Policy3
    KB -->|role_arn| Role
    KB -->|index_arn| VecIndex
    DS -->|knowledge_base_id| KB
    DS -->|bucket_arn| S3Bucket
    BP -->|vector_bucket_arn| VecBucket
    BP -->|VPCe 条件| VPCe

    style ModuleName fill:#ffe6e6,stroke:#d32f2f,stroke-width:4px,stroke-dasharray: 5 5
    style ExtNet fill:#f5f5f5,stroke:#666,stroke-width:2px
    style ExtS3 fill:#f5f5f5,stroke:#666,stroke-width:2px
    style ExtVec fill:#f5f5f5,stroke:#666,stroke-width:2px
```

## 主な機能

- **KB 実行ロール**: Bedrock サービスが引き受ける IAM ロール（3 つのインラインポリシー付与）
- **Bedrock Knowledge Base**: S3 Vectors をベクトルストアとして使用する KB
- **データソース**: S3 バケットとの接続、固定サイズチャンキング設定
- **S3 Vectors バケットポリシー**: VPCe 経由のアクセスのみを許可するポリシー

## 使用方法

### 基本的な使用例

```hcl
module "knowledge_base" {
  source = "../../modules/knowledge-base"

  name_prefix                   = "rag-prod"
  embedding_model_arn           = "arn:aws:bedrock:ap-northeast-1::foundation-model/amazon.titan-embed-text-v2:0"
  embedding_dimensions          = 1024
  s3_data_source_bucket_arn     = module.s3_data_source.bucket_arn
  s3vectors_index_arn           = module.s3_vectors.index_arn
  s3vectors_bucket_arn          = module.s3_vectors.vector_bucket_arn
  s3vectors_bucket_name         = module.s3_vectors.vector_bucket_name
  vpce_s3vectors_id             = module.network.vpce_s3vectors_id
  vpce_bedrock_agent_runtime_id = module.network.vpce_bedrock_agent_runtime_id
}
```

## 入力変数

| 変数名                          | 説明                                          | 型       | デフォルト値 | 必須 |
| ------------------------------- | --------------------------------------------- | -------- | ------------ | ---- |
| `name_prefix`                   | リソース名のプレフィックス                    | `string` | -            | Yes  |
| `embedding_model_arn`           | 埋め込みモデルの ARN                          | `string` | -            | Yes  |
| `embedding_dimensions`          | 埋め込みベクトルの次元数                      | `number` | `1024`       | No   |
| `s3_data_source_bucket_arn`     | ソースドキュメント用 S3 バケットの ARN        | `string` | -            | Yes  |
| `s3vectors_index_arn`           | S3 Vectors インデックスの ARN                 | `string` | -            | Yes  |
| `s3vectors_bucket_arn`          | S3 Vectors バケットの ARN                     | `string` | -            | Yes  |
| `s3vectors_bucket_name`         | S3 Vectors バケット名                         | `string` | -            | Yes  |
| `vpce_s3vectors_id`             | S3 Vectors VPC エンドポイントの ID            | `string` | -            | Yes  |
| `vpce_bedrock_agent_runtime_id` | Bedrock Agent Runtime VPC エンドポイントの ID | `string` | -            | Yes  |

## 出力値

| 出力名                  | 説明                                                |
| ----------------------- | --------------------------------------------------- |
| `knowledge_base_id`     | Bedrock Knowledge Base の ID                        |
| `knowledge_base_arn`    | Bedrock Knowledge Base の ARN（IAM ポリシーで使用） |
| `data_source_id`        | データソースの ID                                   |
| `kb_execution_role_arn` | KB 実行ロールの ARN                                 |

## 技術仕様

- **埋め込みモデル**: Amazon Titan Embed Text V2（1024 次元、FLOAT32）
- **ストレージタイプ**: S3_VECTORS
- **チャンキング戦略**: FIXED_SIZE（512 トークン、20% オーバーラップ）
- **データ削除ポリシー**: DELETE（データソース削除時にベクトルも削除）
- **KB 実行ロール権限**:
  - `bedrock:InvokeModel`（Titan Embed Text V2）
  - `s3:GetObject`, `s3:ListBucket`（データソースバケット）
  - `s3vectors:PutVectors`, `QueryVectors` 等（S3 Vectors）

## 注意事項

- KB 作成後、ドキュメントのインジェスションは手動または API で実行する必要がある（Terraform のスコープ外）
- S3 Vectors バケットポリシーは VPCe 条件を含むため、VPC 外からのアクセスは拒否される
- `knowledge_base_configuration` と `storage_configuration` は作成後に変更不可（再作成が必要）

## 参考資料

- [Bedrock Knowledge Bases ドキュメント](https://docs.aws.amazon.com/bedrock/latest/userguide/knowledge-base.html)
- [S3 Vectors をベクトルストアとして使用](https://docs.aws.amazon.com/bedrock/latest/userguide/knowledge-base-setup-s3vectors.html)
- [Bedrock KB IAM ロール設定](https://docs.aws.amazon.com/bedrock/latest/userguide/kb-permissions.html)
