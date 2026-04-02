# 実行計画

## 要求仕様

- ローカルのclaude codeからOtelを使用した情報収集のPoCを実施したい
- 情報としてはclaude codeからOtelで取得可能な情報の全量を取得したいが、PIIに関わる部分のみ除外したい
  - これは収集情報と個人を紐づけないことで、PoC後の社内展開時のユーザからのハレーションを防ぐ目的である
- PoC後では、収集した情報を社内の管理者が一括で閲覧し、社内ユーザの情報を分析できるようにしたい
  - ただPoCでは作り込まなくていいので、これが実現できることを証明できる程度には作りたい

## 調査結果サマリ

### Claude Code OTel 出力仕様

**シグナルタイプ**: メトリクス（8種）+ イベント/ログ（5種）。トレース/スパンは未対応。

**メトリクス**:
- `claude_code.session.count`, `claude_code.lines_of_code.count`, `claude_code.pull_request.count`
- `claude_code.commit.count`, `claude_code.cost.usage`, `claude_code.token.usage`
- `claude_code.code_edit_tool.decision`, `claude_code.active_time.total`

**イベント**:
- `claude_code.user_prompt` (prompt_length, prompt)
- `claude_code.tool_result` (tool_name, success, duration_ms, error, tool_result_size_bytes)
- `claude_code.api_request` (model, cost_usd, duration_ms, input/output_tokens)
- `claude_code.api_error` (error, status_code, attempt)
- `claude_code.tool_decision` (tool_name, decision, source)

**PII フィールド（除外対象）**:
- `user.email` — OAuth 認証時に付与
- `user.account_uuid` — アカウント UUID
- `user.account_id` — Anthropic 形式のアカウント ID
- `prompt` — デフォルト無効（OTEL_LOG_USER_PROMPTS=1 で有効化）
- `tool_parameters`, `tool_input` — デフォルト無効（OTEL_LOG_TOOL_DETAILS=1 で有効化）

**プロトコル**: OTLP/gRPC (default), OTLP/HTTP (json, protobuf), Prometheus

### リポジトリ現状

空のリポジトリ。ファイルなし。

## 方針

### アーキテクチャ

```
Claude Code → OTel Collector (OTLP/gRPC :4317) → Prometheus (メトリクス)
                                                → Loki (イベント/ログ)
                                                         ↓
                                              Grafana (管理者閲覧UI)
```

- **OTel Collector**: 中間に配置し、PII フィールドを processor で除去してからバックエンドへ転送
- **Prometheus**: メトリクス保存・クエリ
- **Loki**: イベント/ログ保存・クエリ
- **Grafana**: 管理者が一括閲覧するダッシュボード（PoC レベル）
- **Docker Compose**: 全コンポーネントをローカルで起動

### PII 除外戦略

1. **Claude Code 側**: `OTEL_LOG_USER_PROMPTS` と `OTEL_LOG_TOOL_DETAILS` はデフォルト無効のままにする
2. **Claude Code 側**: `OTEL_METRICS_INCLUDE_ACCOUNT_UUID=false` で account ID をメトリクスから除外
3. **OTel Collector 側**: `attributes` processor で `user.email`, `user.account_uuid`, `user.account_id` を削除
4. **結果**: セッション単位の分析は可能だが、個人特定は不可能

### PoC スコープ

- Docker Compose で `docker compose up` 一発で起動できること
- Claude Code の設定例を提供し、すぐにテレメトリ送信を開始できること
- Grafana にプリプロビジョニングされたダッシュボードで管理者閲覧を実現
- 検証手順を文書化し、PoC の成功を確認できること

## タスク一覧

| # | タスク名 | 概要 | 依存 | 並列可 | ステータス |
|---|---------|------|------|--------|----------|
| 01 | infrastructure | Docker Compose + OTel Collector + Prometheus + Loki + Grafana の構築 | - | - | :white_check_mark: 完了 |
| 02 | claude-code-config | Claude Code の OTel 設定ファイル作成（PII 除外設定込み） | 01 | No | :white_check_mark: 完了 |
| 03 | grafana-dashboards | 管理者閲覧用 Grafana ダッシュボードのプロビジョニング | 01 | Yes(02) | :white_check_mark: 完了 |
| 04 | verification | E2E 検証手順の作成と動作確認 | 02,03 | No | :white_check_mark: 完了 |

## 実行順序

1. **01-infrastructure**: 基盤構築（Docker Compose, OTel Collector, バックエンド）
2. **02-claude-code-config** と **03-grafana-dashboards** を並列実行（01 完了後）
3. **04-verification**: 全体の E2E 検証（02, 03 完了後）
