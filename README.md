# Claude Code OTel テレメトリ収集 PoC

Claude Code の OpenTelemetry (OTel) テレメトリを収集・可視化する PoC 環境。Claude Code が送信するメトリクスとログを OTel Collector で受信し、Prometheus / Loki に保存、Grafana ダッシュボードで可視化する。

個人を特定する情報（PII）を収集しない設計とし、利用統計のみを安全に収集することを目的とする。

## アーキテクチャ

```
Claude Code
    │
    │ OTLP/gRPC (:4317)
    ▼
OTel Collector (:4317, :4318, :13133)
    │  ・OTLP 受信
    │  ・PII 属性の削除
    │  ・バッチ処理
    ├──────────────────┐
    │                  │
    ▼                  ▼
Prometheus (:9090)   Loki (:3100)
    │  メトリクス保存    │  ログ保存
    └──────┬───────────┘
           ▼
      Grafana (:3000)
       ダッシュボード表示
```

- **Claude Code**: OTel テレメトリを gRPC で OTel Collector に送信
- **OTel Collector**: テレメトリの受信、PII 除去、バックエンドへの転送
- **Prometheus**: メトリクスの保存（Remote Write 受信）
- **Loki**: ログの保存
- **Grafana**: メトリクス・ログの可視化（プロビジョニング済みダッシュボード）

## 前提条件

- [Docker](https://docs.docker.com/get-docker/) (v20.10 以上推奨)
- [Docker Compose](https://docs.docker.com/compose/install/) (v2 以上)
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code/overview) がインストール済みであること

## クイックスタート

### 1. インフラの起動

```bash
docker compose up -d
```

4つのサービス（otel-collector, prometheus, loki, grafana）が起動する。

### 2. 起動確認

```bash
./scripts/verify.sh
```

全コンポーネントのヘルスチェックを実行し、結果をサマリー表示する。

### 3. Claude Code に OTel 設定を適用

`claude-code-settings/settings.json` の内容を `~/.claude/settings.json` にコピーまたはマージする。詳細は [claude-code-settings/README.md](claude-code-settings/README.md) を参照。

```bash
# 新規の場合
cp claude-code-settings/settings.json ~/.claude/settings.json

# 既存の settings.json がある場合は手動でマージ
```

企業配布（managed settings）については [docs/managed-settings-enforcement.md](docs/managed-settings-enforcement.md) を参照。

### 4. テレメトリの生成と確認

Claude Code を通常通り使用する。セッション開始・API呼び出し・ツール実行などの操作がテレメトリとして送信される。

Grafana ダッシュボードで確認:
- ブラウザで http://localhost:3000 を開く
- 「Claude Code - Overview」ダッシュボードを選択
- メトリクスのエクスポート間隔は60秒、ログは5秒のため、データが表示されるまで少し待つ

### 5. 停止

```bash
docker compose down
```

データを含めて完全に削除する場合:

```bash
docker compose down -v
```

## ディレクトリ構成

```
.
├── README.md                          # 本ファイル
├── docker-compose.yml                 # Docker Compose 定義（4サービス）
├── .gitignore                         # Git 除外設定
├── otel-collector/
│   └── otel-collector-config.yaml     # OTel Collector 設定（受信・PII除去・転送）
├── prometheus/
│   └── prometheus.yml                 # Prometheus 設定
├── loki/
│   └── loki-config.yaml              # Loki 設定
├── grafana/
│   ├── provisioning/
│   │   ├── datasources/
│   │   │   └── datasources.yaml      # データソース定義（Prometheus, Loki）
│   │   └── dashboards/
│   │       └── dashboards.yaml       # ダッシュボードプロビジョニング設定
│   └── dashboards/
│       └── claude-code-overview.json  # Claude Code 概要ダッシュボード
├── claude-code-settings/
│   ├── settings.json                  # Claude Code OTel 設定テンプレート
│   ├── managed-settings.json          # 企業配布用 managed settings
│   └── README.md                      # 設定の適用方法・環境変数の説明
├── docs/
│   └── managed-settings-enforcement.md # Managed Settings による強制適用の詳細
└── scripts/
    ├── verify.sh                      # ヘルスチェック検証スクリプト
    ├── reload.sh                      # 設定変更後の再起動スクリプト
    └── start-claude.sh                # OTel 付き Claude Code 起動スクリプト
```

## PII 除外ポリシー

本 PoC では、収集情報と個人を紐づけないことを方針としている。多層防御により PII の漏洩を防いでいる。

### 第1層: Claude Code 側（クライアント）

| 対策 | 詳細 |
|------|------|
| `OTEL_METRICS_INCLUDE_ACCOUNT_UUID=false` | メトリクスからアカウント UUID を除外 |
| `OTEL_LOG_USER_PROMPTS` 未設定 | ユーザー入力プロンプトを収集しない |
| `OTEL_LOG_TOOL_DETAILS` 未設定 | ツール実行の詳細（ファイル内容・コマンド引数）を収集しない |

### 第2層: OTel Collector 側（サーバー）

OTel Collector の `attributes/remove-pii` プロセッサーで以下の属性を削除:

| 削除する属性 | 理由 |
|-------------|------|
| `user.email` | メールアドレスは直接的な個人識別情報 |
| `user.account_uuid` | アカウント UUID でユーザーを特定可能 |
| `user.account_id` | アカウント ID でユーザーを特定可能 |

クライアント側の設定漏れや将来の仕様変更に備え、サーバー側でも PII を除去する二重防御構成としている。

## エンドポイント一覧

| サービス | URL | 用途 |
|---------|-----|------|
| OTel Collector (gRPC) | `localhost:4317` | Claude Code からのテレメトリ受信 |
| OTel Collector (HTTP) | `localhost:4318` | OTLP/HTTP によるテレメトリ受信 |
| OTel Collector (Health) | http://localhost:13133/ | ヘルスチェック |
| Prometheus | http://localhost:9090 | メトリクス UI・クエリ |
| Prometheus (Health) | http://localhost:9090/-/healthy | ヘルスチェック |
| Loki | http://localhost:3100 | ログ API |
| Loki (Ready) | http://localhost:3100/ready | ヘルスチェック |
| Grafana | http://localhost:3000 | ダッシュボード（認証なし、Admin） |
| Grafana (Health) | http://localhost:3000/api/health | ヘルスチェック |

## 検証手順

### 自動検証

```bash
./scripts/verify.sh
```

全コンポーネントのヘルスチェックとダッシュボードの存在確認を自動実行する。

### テレメトリの到達確認

Claude Code を OTel 設定付きで起動し、何か操作してから確認する。

```bash
# OTel テレメトリ付きで Claude Code を起動（settings.json を上書きしない）
./scripts/start-claude.sh
```

#### Prometheus（メトリクス）

```bash
# 収集済みメトリクス名の一覧
curl -s 'http://localhost:9090/api/v1/label/__name__/values' | jq .

# 特定メトリクスの確認（コスト）
curl -s 'http://localhost:9090/api/v1/query?query=claude_code_cost_usage_USD_total' | jq '.data.result'

# セッション数
curl -s 'http://localhost:9090/api/v1/query?query=claude_code_session_count_total' | jq '.data.result'

# トークン使用量
curl -s 'http://localhost:9090/api/v1/query?query=claude_code_token_usage_tokens_total' | jq '.data.result'

# アクティブ時間
curl -s 'http://localhost:9090/api/v1/query?query=claude_code_active_time_seconds_total' | jq '.data.result'
```

空でない配列が返れば、メトリクスが正常に到達している。メトリクスのエクスポート間隔は 60 秒のため、Claude Code 起動後 1 分以上待つ必要がある。

#### Loki（ログ/イベント）

```bash
# 直近のログを確認
curl -s 'http://localhost:3100/loki/api/v1/query_range' \
  --data-urlencode 'query={service_name="claude-code"}' \
  --data-urlencode 'limit=5' \
  --data-urlencode "start=$(date -d '1 hour ago' +%s)" \
  --data-urlencode "end=$(date +%s)" | jq '.data.result[].stream.event_name' 2>/dev/null

# API リクエストイベントのみ
curl -s 'http://localhost:3100/loki/api/v1/query_range' \
  --data-urlencode 'query={service_name="claude-code", event_name="api_request"}' \
  --data-urlencode 'limit=5' \
  --data-urlencode "start=$(date -d '1 hour ago' +%s)" \
  --data-urlencode "end=$(date +%s)" | jq '.data.result[].stream | {model, cost_usd, input_tokens, output_tokens}'
```

ログのエクスポート間隔は 5 秒のため、ほぼリアルタイムに確認できる。

#### PII 除去の確認

```bash
# Prometheus: user_email ラベルが存在しないことを確認
curl -s 'http://localhost:9090/api/v1/label/user_email/values' | jq .
# → {"status":"success","data":[]} であれば OK

# Loki: user_email ラベルが存在しないことを確認
curl -s 'http://localhost:3100/loki/api/v1/labels' | jq .
# → data 配列に user_email が含まれていなければ OK
```

## デバッグ・生データ確認

### OTel Collector の生ログ（PII 除去後の全データ）

```bash
# リアルタイムで全メトリクス・ログを確認
docker compose logs -f otel-collector

# 直近 5 分のログのみ
docker compose logs --since 5m otel-collector

# メトリクス関連のみフィルタ
docker compose logs -f otel-collector 2>&1 | grep "Metric"

# ログ/イベント関連のみフィルタ
docker compose logs -f otel-collector 2>&1 | grep "LogRecord"
```

> **Note**: `debug` exporter が `verbosity: detailed` で有効化されているため、OTel Collector が処理した全データが stdout に出力される。PII 除去が正しく動作しているかの確認にも使える（`user.email` が出力されていなければ OK）。本番運用時は `debug` exporter を削除すること。

### 各サービスのログ

```bash
# 全サービスのログをリアルタイムで確認
docker compose logs -f

# 特定サービスのみ
docker compose logs -f prometheus
docker compose logs -f loki
docker compose logs -f grafana

# エラーのみフィルタ
docker compose logs otel-collector 2>&1 | grep -i "error\|fail\|drop"
docker compose logs prometheus 2>&1 | grep -i "error\|warn"
```

### Prometheus クエリ UI

ブラウザで http://localhost:9090 を開き、クエリ入力欄で直接 PromQL を実行できる。

```promql
# 例: モデル別のコスト合計
sum by (model) (claude_code_cost_usage_USD_total)

# 例: セッション数の時系列
increase(claude_code_session_count_total[5m])
```

### Grafana Explore

ブラウザで http://localhost:3000/explore を開き、Prometheus / Loki のクエリを対話的に実行できる。

## 設定変更時の手順

設定ファイルの変更後は `reload.sh` でサービスを再起動する。`docker compose restart` では設定変更が反映されないため、必ずこのスクリプトを使うこと。

```bash
# 全サービスを再起動（設定変更 + verify を自動実行）
./scripts/reload.sh

# 特定サービスのみ再起動
./scripts/reload.sh otel-collector         # OTel Collector 設定変更時
./scripts/reload.sh grafana                # ダッシュボード JSON 変更時
./scripts/reload.sh otel-collector grafana # 複数指定
```

### 設定ファイルと再起動対象の対応

| 変更したファイル | 再起動コマンド |
|----------------|---------------|
| `otel-collector/otel-collector-config.yaml` | `./scripts/reload.sh otel-collector` |
| `prometheus/prometheus.yml` | `./scripts/reload.sh prometheus` |
| `docker-compose.yml`（ポート・フラグ等） | `./scripts/reload.sh` |
| `loki/loki-config.yaml` | `./scripts/reload.sh loki` |
| `grafana/dashboards/*.json` | `./scripts/reload.sh grafana` |
| `grafana/provisioning/**/*.yaml` | `./scripts/reload.sh grafana` |
| `claude-code-settings/*.json` | 再起動不要（Claude Code 再起動時に反映） |

> **注意**: `docker compose restart` はコンテナを停止→再起動するだけで、docker-compose.yml や設定ファイルの変更を反映しない。`reload.sh` は内部で `docker compose up -d --force-recreate` を使うため、確実に変更が反映される。

## 社内展開に向けて

本 PoC は検証目的の最小構成であり、社内本番環境への展開には以下の追加対策を推奨する。

### セキュリティ

- **認証の追加**: Grafana の匿名アクセスを無効化し、LDAP / OAuth / SAML 等の認証を設定する
- **TLS の有効化**: OTel Collector の gRPC/HTTP エンドポイント、Grafana、Prometheus、Loki 間の通信を TLS で暗号化する
- **ネットワーク制御**: OTel Collector 以外のポートを外部に公開しない。内部ネットワークのみでバックエンド間通信を行う

### 永続性と可用性

- **永続ストレージ**: Prometheus と Loki のデータを永続ボリュームまたはオブジェクトストレージ（S3等）に保存する
- **データ保持期間**: メトリクス・ログの保持期間を組織のポリシーに合わせて設定する
- **バックアップ**: Grafana のダッシュボード・データソース設定のバックアップ手順を確立する

### 運用

- **アラート設定**: Grafana でアラートルールを設定し、異常（エラー率の急増、API コスト超過等）を検知する
- **リソース制限**: 各コンテナに CPU / メモリの制限を設定する
- **ログローテーション**: コンテナログの肥大化を防ぐためローテーションを設定する

### スケール

- **Managed Settings の配布**: `claude-code-settings/managed-settings.json` を MDM やファイル配布で全利用者に適用する（詳細は [docs/managed-settings-enforcement.md](docs/managed-settings-enforcement.md) 参照）
- **OTEL_RESOURCE_ATTRIBUTES の活用**: チーム名・プロジェクト名等のカスタム属性を追加し、集計・フィルタリングの軸を増やす
- **ダッシュボードの拡張**: チーム別・プロジェクト別の分析ダッシュボードを追加する
