# CLAUDE.md

## プロジェクト概要

このリポジトリは、Amazon Bedrock Knowledge Bases と S3 Vectorsを用いた RAG を Terraform で構築するためのプロジェクトである。

## 開発コマンド

### Linting & Formatting

```bash
# Pre-commitフックの実行（変更ファイルのみ）
pre-commit run
```

#### Terraform 実行手順

```bash
# 0. 環境ディレクトリに移動
cd envs/prod

# 2. プランの確認
terraform plan -out=tfplan

# 3. 適用
terraform apply tfplan
```

## Terraform 構成の特徴

### ディレクトリ構造

### モジュール構造

すべてのコンポーネントは再利用可能な独立モジュールとして実装する

### ベストプラクティス

1. **State 管理**: S3 バックエンド + S3 ネイティブロック（Terraform 1.10 以降）
2. **タグ戦略**: `locals.tf` で共通タグを定義（Environment, Project, ManagedBy）
3. **命名規則**: `{project}-{environment}-{resource-type}-{name}` 形式
4. **バージョン固定**: Terraform 1.13.0+、AWS Provider 6.21.0

## MCP サーバー活用ガイド

このプロジェクトでは以下の MCP サーバーが利用可能である。実装時は積極的に活用すること：

### 1. Terraform MCP Server

**使用タイミング**: Terraform コード生成・検証時

**ベストプラクティス**:

- コード生成前に必ず最新バージョンとドキュメントを確認
- `terraform validate` と `terraform fmt` を実行

### 2. AWS Documentation MCP Server

**使用タイミング**: AWS サービスの仕様確認時

### 機密情報の取り扱い

- `.gitignore` で `*.tfstate`、`*.tfvars`、`.env` を除外済み
- Secrets Manager または Parameter Store を使用

### コードスタイル

- Terraform: 公式フォーマッター（`terraform fmt`）使用
- Markdown: Prettier + textlint（日本語校正）
- JSON: Prettier 使用
- **コメント・ログ出力**: 全てのコード（Terraform、シェルスクリプト、設定ファイル等）においてコメントやログ出力は日本語で記述すること

#### Terraform コメントの粒度

Terraform コードには以下の粒度でコメントを記載すること

1. **リソースブロック単位のコメント**
   - 各リソースの前に区切り線（`# ===...===`）とブロックコメントを配置
   - リソースの役割、目的、外部との接続関係を 2〜4 行で説明
   - 例: 「外部からの OTLP/HTTP トラフィック（ポート 4318）を受信し、ECS Fargate で実行されている OTel Collector タスクに転送します。」

2. **パラメータ単位のコメント**
   - 重要なパラメータには行末コメントを付与
   - パラメータの意味だけでなく、**なぜその値を使うのか、目的は何か**を記載
   - 例: `internal = false # インターネット向けALB`
   - 例: `enable_http2 = true # HTTP/2サポートを有効化（パフォーマンス向上）`

3. **設定値の意図を説明**
   - 数値の意味と理由を明記
   - 例: `healthy_threshold = 2 # 正常判定：連続2回成功でHealthy`
   - 例: `deregistration_delay = 30 # ターゲットの登録解除時の待機時間（秒）`

4. **環境別の推奨事項を記載**
   - 開発環境と本番環境で設定が異なる場合は、その理由を明記
   - 例: `enable_deletion_protection = var.enable_deletion_protection # 削除保護（本番環境では有効化を推奨、開発環境では無効化して柔軟性を確保）`

このコメント粒度により、コードを読む人が設定の意図と背景を理解しやすくなる。

#### モジュール README.md の書き方

各 Terraform モジュール（`modules/*/`）には、必ず README.md を配置すること。以下の構造に従って記載する（`modules/alb/README.md` を参照）：

##### 必須セクション（記載順）

1. **タイトル**（`# <モジュール名> モジュール`）
   - 例: `# ALB モジュール`

2. **概要**（`## 概要`）
   - モジュールの役割と目的を 2〜3 文で説明
   - 何を構築するのか、なぜ必要なのかを明確に記載

3. **アーキテクチャ**（`## アーキテクチャ`）
   - **必須**: Mermaid 図を使用してアーキテクチャを視覚化
   - **重要**: 本モジュールの構築範囲を図中に明示すること
     - `subgraph "🔧 本モジュール（modules/<名前>）の構築範囲"` で囲む
     - 赤い破線ボーダーで強調（`stroke-dasharray: 5 5`）
   - 外部依存（他モジュールで構築されるリソース）も明記
   - 例: 「パブリックサブネット（modules/network で構築）」

4. **主な機能**（`## 主な機能`）
   - モジュールが提供する主要な機能を箇条書きで列挙
   - 各機能の詳細を簡潔に説明

5. **使用方法**（`## 使用方法`）
   - 基本的な使用例を HCL コードブロックで提示
   - 複数のユースケースがある場合は、サブセクションで分ける
   - 例: 「### 基本的な使用例」「### 削除保護を有効化する場合」

6. **入力変数**（`## 入力変数`）
   - **必須**: Markdown 表形式で記載
   - 列: `変数名` | `説明` | `型` | `デフォルト値` | `必須`
   - 全ての変数を漏れなく記載
   - 説明は具体的に（単に「VPC ID」ではなく「ALB を配置する VPC の ID」）

7. **出力値**（`## 出力値`）
   - **必須**: Markdown 表形式で記載
   - 列: `出力名` | `説明`
   - 全ての出力値を記載
   - 説明は利用目的を含める（「Route53 Alias レコード用」など）

8. **技術仕様**（`## 技術仕様`）
   - 設定値の詳細（ポート番号、タイムアウト値、ヘルスチェック設定など）
   - 内部の実装詳細
   - パフォーマンスやスケーリングに関する情報

9. **注意事項**（`## 注意事項`）
   - 利用時の重要な注意点
   - 前提条件や依存関係
   - 環境別の推奨設定

10. **参考資料**（`## 参考資料`）
    - 公式ドキュメントへのリンク
    - 関連する技術仕様へのリンク

##### Mermaid 図の要件

本モジュールの構築範囲を明示するため、以下のパターンを使用する：

```mermaid
subgraph ModuleName["🔧 本モジュール（modules/<名前>）の構築範囲"]
    # 本モジュールが構築するリソース
end

subgraph ExternalDep["外部リソース（modules/<他モジュール> で構築）"]
    # 依存する外部リソース
end

style ModuleName fill:#ffe6e6,stroke:#d32f2f,stroke-width:4px,stroke-dasharray: 5 5
style ExternalDep fill:#f5f5f5,stroke:#666,stroke-width:2px
```

**スタイル規則**:

- 本モジュール構築範囲: 淡い赤 + 赤い破線（`fill:#ffe6e6,stroke:#d32f2f,stroke-dasharray: 5 5`）
- 外部依存: グレー（`fill:#f5f5f5,stroke:#666`）
- ノードラベルに構築元を明記（例: `["ECS Fargate<br/>modules/grafana"]`）
