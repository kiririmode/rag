# 実装計画: 二経路 Bedrock RAG アーキテクチャ（Terraform）

## Context

Bedrock への推論（InvokeModel）はインターネット経由で許可しつつ、Bedrock Knowledge Bases（KB）を介した RAG は S3 Vectors 上のベクトル情報に到達し得るためインターネット起点を禁止する。「ネットワーク境界」と「IAM（API 種別）」の二層で分離を強制するアーキテクチャを Terraform で構築する。

**スコープ**: インフラ基盤のみ（VPC、VPCe、IAM、KB、S3 Vectors）。コンピュートレイヤーは後続タスク。

---

## モジュール構成

| モジュール               | 責務                                                                                                                            |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------------- |
| `modules/network`        | VPC、サブネット、IGW、ルートテーブル、VPC エンドポイント（Bedrock Agent Runtime, S3 Vectors, S3 Gateway）、セキュリティグループ |
| `modules/s3-data-source` | RAG ソースドキュメント用 S3 バケット                                                                                            |
| `modules/s3-vectors`     | S3 Vectors ベクトルバケット + インデックス                                                                                      |
| `modules/knowledge-base` | Bedrock KB、データソース、KB 実行ロール、S3 Vectors バケットポリシー                                                            |
| `modules/iam`            | アプリ用 IAM ロール（RolePublicInference + RolePrivateRAG）                                                                     |

---

## ファイル構成

```
envs/prod/
├── backend.tf          # （既存）
├── versions.tf         # Terraform/Provider バージョン
├── variables.tf        # 環境変数
├── locals.tf           # 共通タグ、命名プレフィックス
├── main.tf             # 全モジュール呼び出し
└── outputs.tf          # 出力値

modules/
├── network/
│   ├── main.tf             # VPC, サブネット, IGW, ルートテーブル
│   ├── vpc_endpoints.tf    # VPCe 3種（Bedrock Agent Runtime, S3 Vectors, S3 Gateway）
│   ├── security_groups.tf  # VPCe 用 SG
│   ├── variables.tf
│   ├── outputs.tf
│   └── README.md
├── s3-data-source/
│   ├── main.tf             # S3 バケット（暗号化、バージョニング、パブリックアクセスブロック）
│   ├── variables.tf
│   ├── outputs.tf
│   └── README.md
├── s3-vectors/
│   ├── main.tf             # aws_s3vectors_vector_bucket + aws_s3vectors_index
│   ├── variables.tf
│   ├── outputs.tf
│   └── README.md
├── knowledge-base/
│   ├── main.tf             # aws_bedrockagent_knowledge_base + data_source + s3vectors_bucket_policy
│   ├── iam.tf              # KB 実行ロール（bedrock.amazonaws.com 信頼）
│   ├── variables.tf
│   ├── outputs.tf
│   └── README.md
└── iam/
    ├── main.tf             # RolePublicInference + RolePrivateRAG
    ├── variables.tf
    ├── outputs.tf
    └── README.md
```

---

## 依存関係

```
network ──────┬──────────────────────────> iam
              │                             ↑
s3-data-source ──┐                          │
              │  │                          │
s3-vectors ───┤  │                          │
              │  │                          │
              └──┴──> knowledge-base ───────┘
```

- `network`: 依存なし（最初に作成）
- `s3-data-source`: 依存なし
- `s3-vectors`: 依存なし（バケットポリシーは knowledge-base で設定）
- `knowledge-base`: network（VPCe ID）、s3-data-source（バケット ARN）、s3-vectors（インデックス ARN）に依存
- `iam`: network（VPCe ID）、knowledge-base（KB ARN）に依存

---

## 主要リソース詳細

### 1. modules/network

- **VPC**: `10.0.0.0/16`、DNS サポート・ホスト名有効
- **パブリックサブネット**: 2 AZ（`10.0.1.0/24`, `10.0.2.0/24`）- 将来のパブリック推論用
- **プライベートサブネット**: 2 AZ（`10.0.11.0/24`, `10.0.12.0/24`）- VPCe 配置先
- **IGW**: パブリックサブネット用
- **NAT Gateway**: なし（コスト削減。外部通信不要の設計）
- **VPC エンドポイント**:
  - `com.amazonaws.ap-northeast-1.bedrock-agent-runtime`（Interface）- KB API アクセス用
  - `com.amazonaws.ap-northeast-1.s3vectors`（Interface）- S3 Vectors アクセス用
  - `com.amazonaws.ap-northeast-1.s3`（Gateway）- ソースドキュメントアクセス用
- **SG**: VPC 内 CIDR からの HTTPS（443）のみ許可

### 2. modules/s3-data-source

- S3 バケット（`{project}-{env}-data-source`）
- AES256 暗号化、バージョニング有効、パブリックアクセス全ブロック

### 3. modules/s3-vectors

- `aws_s3vectors_vector_bucket`: ベクトルバケット
- `aws_s3vectors_index`: dimension=1024, data_type=float32, distance_metric=cosine
- バケットポリシーは knowledge-base モジュールで設定（循環依存回避）

### 4. modules/knowledge-base

- **KB 実行ロール**: bedrock.amazonaws.com 信頼。3 つのインラインポリシー:
  - 埋め込みモデル呼び出し（`bedrock:InvokeModel` → Titan V2）
  - S3 データソース読み取り（`s3:ListBucket`, `s3:GetObject`）
  - S3 Vectors 操作（`s3vectors:PutVectors`, `QueryVectors` 等）
- **Bedrock KB**: S3_VECTORS ストレージ、Titan Embed Text V2（1024 次元）
- **データソース**: S3 バケット接続、固定サイズチャンキング（512 トークン、20% オーバーラップ）
- **S3 Vectors バケットポリシー**: KB 実行ロール + VPCe 条件のみ許可

### 5. modules/iam

- **RolePublicInference**（同一アカウント root 信頼）:
  - Allow: `bedrock:InvokeModel`, `bedrock:InvokeModelWithResponseStream`（全 FM）
  - Deny: `bedrock:Retrieve`, `bedrock:RetrieveAndGenerate`, `bedrock-agent-runtime:*`
- **RolePrivateRAG**（同一アカウント root 信頼）:
  - Allow: `bedrock:Retrieve`, `bedrock:RetrieveAndGenerate`（KB ARN 限定 + `aws:SourceVpce` 条件）
  - Allow: `bedrock:InvokeModel`（RAG 応答生成用、VPCe 条件付き）

---

## 環境設定（envs/prod）

### versions.tf

- Terraform >= 1.13.0
- AWS Provider ~> 6.21
- リージョン: ap-northeast-1
- `default_tags` で共通タグ自動付与

### locals.tf

- `name_prefix = "rag-prod"`
- `common_tags = { Environment, Project, ManagedBy }`
- `embedding_model_arn`

### variables.tf

- `project`, `environment`, `region`, `vpc_cidr`, `public_subnet_cidrs`, `private_subnet_cidrs`, `embedding_model_id`, `embedding_dimensions`

---

## 実装順序

1. `envs/prod/versions.tf`, `locals.tf`, `variables.tf`
2. `modules/network`（VPC、サブネット、VPCe、SG）
3. `modules/s3-data-source`（S3 バケット）
4. `modules/s3-vectors`（ベクトルバケット、インデックス）
5. `modules/knowledge-base`（KB 実行ロール、KB、データソース、バケットポリシー）
6. `modules/iam`（公開推論ロール、プライベート RAG ロール）
7. `envs/prod/main.tf`, `outputs.tf`（モジュール結合）
8. 各モジュールの `README.md`

---

## 検証手順

```bash
cd envs/prod

# 1. フォーマットとバリデーション
terraform fmt -recursive ../..
terraform validate

# 2. プラン確認
terraform plan -out=tfplan

# 3. 段階的適用
terraform apply -target=module.network -target=module.s3_data_source
terraform apply -target=module.s3_vectors
terraform apply -target=module.knowledge_base
terraform apply -target=module.iam
terraform plan  # 差分なしを確認

# 4. 事後確認
# - VPCe が available 状態か確認
# - KB が ACTIVE 状態か確認: aws bedrock-agent get-knowledge-base --knowledge-base-id <id>
# - テストドキュメントをアップロードしてインジェスション実行
# - VPC 内からの RetrieveAndGenerate 呼び出しテスト
# - パブリック推論ロールで KB API が Deny されることを確認
```
