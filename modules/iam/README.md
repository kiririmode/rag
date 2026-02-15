# IAM モジュール

## 概要

二経路 Bedrock RAG アーキテクチャにおけるアプリケーション用 IAM ロールを構築するモジュール。パブリック推論ロール（インターネット経由の直接推論）とプライベート RAG ロール（VPCe 経由の KB アクセス）を作成し、ネットワーク境界と IAM ポリシーの二層でアクセス制御を実現する。

## アーキテクチャ

```mermaid
graph TB
    subgraph ModuleName["🔧 本モジュール（modules/iam）の構築範囲"]
        subgraph PubRole["パブリック推論ロール"]
            PubAllow["Allow:<br/>InvokeModel<br/>InvokeModelWithResponseStream"]
            PubDeny["Deny:<br/>Retrieve<br/>RetrieveAndGenerate<br/>bedrock-agent-runtime:*"]
        end

        subgraph PriRole["プライベート RAG ロール"]
            PriKB["Allow:<br/>Retrieve / RetrieveAndGenerate<br/>（KB ARN 限定 + VPCe 条件）"]
            PriInvoke["Allow:<br/>InvokeModel<br/>（VPCe 条件）"]
        end
    end

    subgraph ExternalDep["外部リソース"]
        KB["Bedrock Knowledge Base<br/>modules/knowledge-base"]
        VPCe["VPC エンドポイント<br/>modules/network"]
    end

    Internet["インターネット経由"] -->|直接推論| PubRole
    VPCeAccess["VPCe 経由"] -->|RAG| PriRole
    PriKB -->|KB ARN 制限| KB
    PriKB -->|aws:SourceVpce 条件| VPCe
    PriInvoke -->|aws:SourceVpce 条件| VPCe

    style ModuleName fill:#ffe6e6,stroke:#d32f2f,stroke-width:4px,stroke-dasharray: 5 5
    style ExternalDep fill:#f5f5f5,stroke:#666,stroke-width:2px
```

## 主な機能

- **パブリック推論ロール（RolePublicInference）**:
  - Bedrock の直接推論 API（InvokeModel, InvokeModelWithResponseStream）を許可
  - KB 関連 API（Retrieve, RetrieveAndGenerate, bedrock-agent-runtime:\*）を明示的に Deny
- **プライベート RAG ロール（RolePrivateRAG）**:
  - VPCe 経由でのみ KB API（Retrieve, RetrieveAndGenerate）を許可（KB ARN 限定）
  - VPCe 経由でのみ InvokeModel を許可（RAG 応答生成用）

## 使用方法

### 基本的な使用例

```hcl
module "iam" {
  source = "../../modules/iam"

  name_prefix                   = "rag-prod"
  knowledge_base_arn            = module.knowledge_base.knowledge_base_arn
  vpce_bedrock_agent_runtime_id = module.network.vpce_bedrock_agent_runtime_id
}
```

## 入力変数

| 変数名                          | 説明                                                        | 型       | デフォルト値 | 必須 |
| ------------------------------- | ----------------------------------------------------------- | -------- | ------------ | ---- |
| `name_prefix`                   | リソース名のプレフィックス                                  | `string` | -            | Yes  |
| `knowledge_base_arn`            | Bedrock Knowledge Base の ARN（RAG ロールの権限制限に使用） | `string` | -            | Yes  |
| `vpce_bedrock_agent_runtime_id` | Bedrock Agent Runtime VPC エンドポイントの ID               | `string` | -            | Yes  |

## 出力値

| 出力名                       | 説明                                                         |
| ---------------------------- | ------------------------------------------------------------ |
| `public_inference_role_arn`  | パブリック推論ロールの ARN（インターネット経由の直接推論用） |
| `public_inference_role_name` | パブリック推論ロールの名前                                   |
| `private_rag_role_arn`       | プライベート RAG ロールの ARN（VPCe 経由の KB アクセス用）   |
| `private_rag_role_name`      | プライベート RAG ロールの名前                                |

## 技術仕様

- **信頼ポリシー**: 同一アカウント root を信頼（コンピュートリソースから AssumeRole で使用）
- **パブリック推論ロール**:
  - Allow: `bedrock:InvokeModel`, `bedrock:InvokeModelWithResponseStream`（全モデル）
  - Deny: `bedrock:Retrieve`, `bedrock:RetrieveAndGenerate`, `bedrock-agent-runtime:*`
- **プライベート RAG ロール**:
  - Allow: `bedrock:Retrieve`, `bedrock:RetrieveAndGenerate`（特定 KB ARN + `aws:SourceVpce` 条件）
  - Allow: `bedrock:InvokeModel`（全モデル + `aws:SourceVpce` 条件）

## 注意事項

- 両ロールの信頼ポリシーは同一アカウント root を信頼しているため、アカウント内の任意の IAM エンティティが AssumeRole 可能
- コンピュートリソース（EC2, Lambda, ECS 等）のロールに応じて、適切なロールを引き受けさせる必要がある
- プライベート RAG ロールは VPCe 条件により、VPC 外からの KB API 呼び出しは拒否される

## 参考資料

- [Bedrock IAM ポリシー](https://docs.aws.amazon.com/bedrock/latest/userguide/security-iam.html)
- [VPC エンドポイントポリシー](https://docs.aws.amazon.com/vpc/latest/privatelink/vpc-endpoints-access.html)
- [IAM 条件キー aws:SourceVpce](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-keys.html#condition-keys-sourcevpce)
