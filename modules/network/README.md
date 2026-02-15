# Network モジュール

## 概要

RAG システムの基盤ネットワークインフラを構築するモジュール。VPC、サブネット、インターネットゲートウェイ、ルートテーブル、および VPC エンドポイントを作成し、「パブリック推論」と「プライベート RAG」の二経路アーキテクチャを実現する。

## アーキテクチャ

```mermaid
graph TB
    subgraph ModuleName["🔧 本モジュール（modules/network）の構築範囲"]
        VPC["VPC<br/>10.0.0.0/16"]

        subgraph PublicSubnets["パブリックサブネット"]
            PubSub1["10.0.1.0/24<br/>AZ-a"]
            PubSub2["10.0.2.0/24<br/>AZ-c"]
        end

        subgraph PrivateSubnets["プライベートサブネット"]
            PriSub1["10.0.11.0/24<br/>AZ-a"]
            PriSub2["10.0.12.0/24<br/>AZ-c"]
        end

        IGW["Internet Gateway"]
        PubRT["パブリック<br/>ルートテーブル"]
        PriRT["プライベート<br/>ルートテーブル"]

        VPCeBR["VPCe: Bedrock<br/>Agent Runtime<br/>（Interface）"]
        VPCeS3V["VPCe: S3 Vectors<br/>（Interface）"]
        VPCeS3["VPCe: S3<br/>（Gateway）"]

        SG["セキュリティグループ<br/>HTTPS 443 のみ"]
    end

    Internet["インターネット"]

    Internet --> IGW
    IGW --> PubRT
    PubRT --> PubSub1
    PubRT --> PubSub2
    PriRT --> PriSub1
    PriRT --> PriSub2
    SG --> VPCeBR
    SG --> VPCeS3V
    VPCeBR --> PriSub1
    VPCeBR --> PriSub2
    VPCeS3V --> PriSub1
    VPCeS3V --> PriSub2
    VPCeS3 --> PriRT

    style ModuleName fill:#ffe6e6,stroke:#d32f2f,stroke-width:4px,stroke-dasharray: 5 5
```

## 主な機能

- **VPC**: DNS サポート・ホスト名を有効にした基盤ネットワーク
- **パブリックサブネット**: 2 AZ 構成、IGW 経由のインターネットアクセス（将来のパブリック推論用）
- **プライベートサブネット**: 2 AZ 構成、VPC エンドポイントの ENI 配置先
- **VPC エンドポイント**:
  - Bedrock Agent Runtime（Interface 型）: KB API アクセス用
  - S3 Vectors（Interface 型）: ベクトルデータアクセス用
  - S3（Gateway 型）: ソースドキュメントアクセス用
- **セキュリティグループ**: VPC 内 CIDR からの HTTPS（443）のみ許可

## 使用方法

### 基本的な使用例

```hcl
module "network" {
  source = "../../modules/network"

  name_prefix          = "rag-prod"
  vpc_cidr             = "10.0.0.0/16"
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24"]
  region               = "ap-northeast-1"
}
```

## 入力変数

| 変数名                 | 説明                                              | 型             | デフォルト値 | 必須 |
| ---------------------- | ------------------------------------------------- | -------------- | ------------ | ---- |
| `name_prefix`          | リソース名のプレフィックス（例: rag-prod）        | `string`       | -            | Yes  |
| `vpc_cidr`             | VPC の CIDR ブロック                              | `string`       | -            | Yes  |
| `public_subnet_cidrs`  | パブリックサブネットの CIDR ブロック（2 AZ 分）   | `list(string)` | -            | Yes  |
| `private_subnet_cidrs` | プライベートサブネットの CIDR ブロック（2 AZ 分） | `list(string)` | -            | Yes  |
| `region`               | AWS リージョン                                    | `string`       | -            | Yes  |

## 出力値

| 出力名                          | 説明                                                                |
| ------------------------------- | ------------------------------------------------------------------- |
| `vpc_id`                        | VPC の ID                                                           |
| `vpc_cidr`                      | VPC の CIDR ブロック                                                |
| `public_subnet_ids`             | パブリックサブネットの ID リスト                                    |
| `private_subnet_ids`            | プライベートサブネットの ID リスト                                  |
| `vpce_bedrock_agent_runtime_id` | Bedrock Agent Runtime VPC エンドポイントの ID（IAM 条件キーで使用） |
| `vpce_s3vectors_id`             | S3 Vectors VPC エンドポイントの ID                                  |
| `vpce_s3_id`                    | S3 Gateway VPC エンドポイントの ID                                  |
| `vpce_security_group_id`        | VPC エンドポイント用セキュリティグループの ID                       |

## 技術仕様

- **VPC CIDR**: `10.0.0.0/16`（65,536 IP アドレス）
- **サブネット構成**: パブリック 2 AZ + プライベート 2 AZ
- **NAT Gateway**: なし（コスト削減。プライベートサブネットは VPCe 経由のみ通信）
- **VPCe セキュリティグループ**: インバウンド TCP 443（VPC CIDR から）、アウトバウンド全許可
- **Interface VPCe**: プライベート DNS 有効（標準エンドポイント名で到達可能）

## 注意事項

- NAT Gateway を配置していないため、プライベートサブネット内のリソースはインターネットにアクセスできない
- VPC エンドポイントの Interface 型は ENI を作成するため、利用料金が発生する
- パブリックサブネットは現時点ではコンピュートリソースを配置していない（後続タスクで追加予定）

## 参考資料

- [AWS VPC ドキュメント](https://docs.aws.amazon.com/vpc/latest/userguide/)
- [VPC エンドポイント](https://docs.aws.amazon.com/vpc/latest/privatelink/vpc-endpoints.html)
- [Bedrock VPC エンドポイント](https://docs.aws.amazon.com/bedrock/latest/userguide/vpc-interface-endpoints.html)
