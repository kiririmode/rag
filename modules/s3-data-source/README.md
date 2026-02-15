# S3 Data Source モジュール

## 概要

Bedrock Knowledge Bases のデータソースとなる S3 バケットを構築するモジュール。RAG で検索対象となるドキュメント（PDF、テキスト等）を格納する。セキュリティベストプラクティスに従い、暗号化・バージョニング・パブリックアクセスブロックを有効化する。

## アーキテクチャ

```mermaid
graph LR
    subgraph ModuleName["🔧 本モジュール（modules/s3-data-source）の構築範囲"]
        S3["S3 バケット<br/>{prefix}-data-source"]
        Enc["SSE-S3 暗号化<br/>AES256"]
        Ver["バージョニング<br/>有効"]
        Pub["パブリックアクセス<br/>全ブロック"]
    end

    subgraph ExternalDep["外部リソース（modules/knowledge-base で構築）"]
        KB["Bedrock<br/>Knowledge Base"]
        DS["データソース設定"]
    end

    S3 --> Enc
    S3 --> Ver
    S3 --> Pub
    DS -->|bucket_arn| S3
    KB --> DS

    style ModuleName fill:#ffe6e6,stroke:#d32f2f,stroke-width:4px,stroke-dasharray: 5 5
    style ExternalDep fill:#f5f5f5,stroke:#666,stroke-width:2px
```

## 主な機能

- **S3 バケット**: ソースドキュメント格納用バケット
- **サーバーサイド暗号化**: AES256（SSE-S3）による自動暗号化
- **バージョニング**: ドキュメントの変更履歴管理と誤削除からの復旧
- **パブリックアクセスブロック**: 全てのパブリックアクセスをブロック

## 使用方法

### 基本的な使用例

```hcl
module "s3_data_source" {
  source = "../../modules/s3-data-source"

  name_prefix = "rag-prod"
}
```

## 入力変数

| 変数名        | 説明                                       | 型       | デフォルト値 | 必須 |
| ------------- | ------------------------------------------ | -------- | ------------ | ---- |
| `name_prefix` | リソース名のプレフィックス（例: rag-prod） | `string` | -            | Yes  |

## 出力値

| 出力名       | 説明                                           |
| ------------ | ---------------------------------------------- |
| `bucket_arn` | S3 バケットの ARN（KB データソース設定で使用） |
| `bucket_id`  | S3 バケットの ID（バケット名）                 |

## 技術仕様

- **バケット名**: `{name_prefix}-data-source`
- **暗号化**: SSE-S3（AES256）、バケットキー有効
- **バージョニング**: 有効
- **パブリックアクセス**: 4 種類すべてブロック

## 注意事項

- バケットポリシーは設定していないため、IAM ポリシーでアクセス制御を行う
- KB 実行ロールには `s3:GetObject` と `s3:ListBucket` 権限が必要（knowledge-base モジュールで設定）
- ドキュメントのアップロードは Terraform のスコープ外（手動または CI/CD で実施）

## 参考資料

- [Amazon S3 ドキュメント](https://docs.aws.amazon.com/s3/index.html)
- [Bedrock KB S3 データソース](https://docs.aws.amazon.com/bedrock/latest/userguide/knowledge-base-ds-s3.html)
