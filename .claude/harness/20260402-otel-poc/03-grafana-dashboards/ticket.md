# Task: grafana-dashboards

## 概要

管理者が社内ユーザのClaude Code利用状況を一括閲覧できるGrafanaダッシュボードを作成する。PoCレベルだが「これが実現できることを証明できる程度」の完成度。

## 要求仕様（関連部分）

- PoC後では、収集した情報を社内の管理者が一括で閲覧し、社内ユーザの情報を分析できるようにしたい
- ただPoCでは作り込まなくていいので、これが実現できることを証明できる程度には作りたい

## 前提（Task 01 の成果）

- Grafana が localhost:3000 で起動
- Prometheus データソース (http://prometheus:9090) がプロビジョニング済み
- Loki データソース (http://loki:3100) がプロビジョニング済み
- ダッシュボード JSON は ./grafana/dashboards/ に配置すれば自動読み込み
- grafana/provisioning/dashboards/dashboards.yaml が /var/lib/grafana/dashboards/ を読み込み先に設定済み

## Claude Code が送信するデータ

### メトリクス (Prometheus)
- `claude_code_session_count` - セッション数
- `claude_code_lines_of_code_count` - 変更行数 (type: added/removed)
- `claude_code_pull_request_count` - PR作成数
- `claude_code_commit_count` - コミット数
- `claude_code_cost_usage` - セッションコスト (USD)
- `claude_code_token_usage` - トークン消費量
- `claude_code_code_edit_tool_decision` - コード編集ツール判断 (decision: accept/reject)
- `claude_code_active_time_total` - アクティブ時間 (秒)

### イベント/ログ (Loki)
- `claude_code.user_prompt` - プロンプトイベント (prompt_length)
- `claude_code.tool_result` - ツール実行結果 (tool_name, success, duration_ms)
- `claude_code.api_request` - APIリクエスト (model, cost_usd, duration_ms, input/output_tokens)
- `claude_code.api_error` - APIエラー (error, status_code)
- `claude_code.tool_decision` - ツール判断 (tool_name, decision, source)

## ステータス

- [x] 完了条件合意
- [x] 実装完了
- [x] 評価合格

## 完了条件

### Generator 提案

1. `grafana/dashboards/claude-code-overview.json` が有効な Grafana ダッシュボード JSON として存在する
2. ダッシュボード設定: uid="claude-code-overview", title="Claude Code - Overview", tags=["claude-code","otel"], time range=Last 24h, refresh=30s, editable=true, schemaVersion <= 39
3. Row 1 (サマリ): Stat パネル4つ (Total Sessions, Total Cost, Total Tokens, Active Time) が存在し、それぞれ対応する Prometheus メトリクスを参照
4. Row 2 (時系列): Time series パネル3つ (Sessions Over Time, Cost Over Time, Token Usage Over Time) が存在し、increase() または rate() を使用
5. Row 3 (コード活動): Lines of Code Changes (added/removed スタック表示), Commits (Stat), Pull Requests (Stat) の3パネルが存在
6. Row 4 (ログ): Loki を使った Recent Events (Logs パネル) と API Requests by Model (Table パネル) の2パネルが存在
7. datasource 参照は uid ベース: Prometheus は "prometheus", Loki は "loki" を使用
8. `grafana/provisioning/datasources/datasources.yaml` に uid フィールドが追加されている (prometheus, loki)
9. JSON は `jq .` でパース可能な有効な JSON である

### Evaluator 修正

**承認する条件:**
- 条件1: ファイル存在確認は基本的かつ必要。承認
- 条件2: ダッシュボード設定の各フィールドは仕様どおり。承認
- 条件7: uid ベースの datasource 参照は仕様要件。承認
- 条件8: datasources.yaml に uid を追加しないと条件7が機能しない。承認
- 条件9: JSON の妥当性検証は基本。承認

**修正を求める条件:**
- 条件3: Stat パネルの reducer 指定が欠落している。仕様では "sum" or "lastNotNull" を使うこととされている。各パネルが適切な reducer を持っていることを条件に含めるべき。また Active Time が「時間に変換」されていることの確認（unit: h もしくは計算式で /3600）を明記すべき
- 条件4: increase() または rate() の使用は承認するが、対象メトリクスが正しいことを明記すべき（Sessions → claude_code_session_count, Cost → claude_code_cost_usage, Tokens → claude_code_token_usage）
- 条件5: Lines of Code Changes パネルが Time series であることを明記すべき（仕様では Time series + Stat パネルとなっている）。また stacking 設定が JSON 内に実際に存在することを検証条件に含めるべき
- 条件6: Loki クエリが LogQL 構文であることを確認する条件が欲しい。最低限 `{job="otel-collector"}` またはそれに類する label selector が含まれていること

**追加を求める条件:**
- なし。PoCレベルのタスクとして、上記修正で十分な網羅性がある

**削除を求める条件:**
- なし

### 合意済み完了条件

1. `grafana/dashboards/claude-code-overview.json` が有効な Grafana ダッシュボード JSON として存在する
2. ダッシュボード設定: uid="claude-code-overview", title="Claude Code - Overview", tags=["claude-code","otel"], time range=Last 24h, refresh=30s, editable=true, schemaVersion <= 39
3. Row 1 (サマリ): Stat パネル4つ (Total Sessions, Total Cost, Total Tokens, Active Time) が存在し、それぞれ対応する Prometheus メトリクスを参照。各パネルは reducer: lastNotNull を持つ。Active Time は時間変換されている (unit: h もしくは計算式で /3600)
4. Row 2 (時系列): Time series パネル3つ (Sessions Over Time, Cost Over Time, Token Usage Over Time) が存在し、increase() を使用。対象メトリクスは Sessions=claude_code_session_count, Cost=claude_code_cost_usage, Tokens=claude_code_token_usage
5. Row 3 (コード活動): Lines of Code Changes (Time series, added/removed スタック表示、stacking 設定が JSON 内に存在), Commits (Stat), Pull Requests (Stat) の3パネルが存在
6. Row 4 (ログ): Loki を使った Recent Events (Logs パネル) と API Requests by Model (Table パネル) の2パネルが存在。Loki クエリに LogQL label selector ({} 構文) が含まれている
7. datasource 参照は uid ベース: Prometheus は "prometheus", Loki は "loki" を使用
8. `grafana/provisioning/datasources/datasources.yaml` に uid フィールドが追加されている (prometheus, loki)
9. JSON は `jq .` でパース可能な有効な JSON である

## 作業ログ

### Iteration 1

**実施内容:**
- `grafana/provisioning/datasources/datasources.yaml` に uid フィールドを追加 (prometheus, loki)
- `grafana/dashboards/claude-code-overview.json` を新規作成 (12パネル、4 Row 構成)
  - Row 1: Stat x4 (Total Sessions, Total Cost, Total Tokens, Active Time) - 全て reducer: lastNotNull、Active Time は /3600 + unit: h
  - Row 2: Time series x3 (Sessions/Cost/Token Over Time) - increase()[5m] 使用、対象メトリクス明記
  - Row 3: Time series x1 (Lines of Code Changes, stacking: normal) + Stat x2 (Commits, Pull Requests)
  - Row 4: Logs パネル (Loki, `{exporter="OTLP"}`) + Table パネル (Loki, LogQL json parsing)
- datasource 参照は全て uid ベース
- JSON は jq でパース成功を確認済み

**自己評価:**
- Table パネル (API Requests by Model) の LogQL クエリは実際のログフォーマットに依存するため、実環境で微調整が必要になる可能性がある
- schemaVersion: 39 を使用しており Grafana 10.x 系で動作するが、古いバージョンでは未検証

**Evaluator 判定:** PASS

**個別判定:**

| # | 完了条件 | 判定 | 根拠 |
|---|---------|------|------|
| 1 | ファイル存在・有効な JSON | PASS | `grafana/dashboards/claude-code-overview.json` が存在し、jq でパース成功 |
| 2 | ダッシュボード設定 | PASS | uid="claude-code-overview", title="Claude Code - Overview", tags=["claude-code","otel"], time=now-24h/now, refresh="30s", editable=true, schemaVersion=39 を確認 |
| 3 | Row 1 Stat パネル x4 + reducer + Active Time 時間変換 | PASS | 4パネル全て type:stat, reducer:lastNotNull を確認。Active Time は expr に `/3600` + unit:"h" の両方あり |
| 4 | Row 2 Time series x3 + increase() + 正しいメトリクス名 | PASS | Sessions=claude_code_session_count, Cost=claude_code_cost_usage, Tokens=claude_code_token_usage、全て increase()[5m] 使用 |
| 5 | Row 3: Lines of Code Changes (timeseries+stacking) + Commits/PR (stat) | PASS | id:8 は type:timeseries, stacking.mode="normal" を確認。added/removed の2クエリ。id:9,10 は type:stat + reducer:lastNotNull |
| 6 | Row 4: Logs + Table, LogQL label selector | PASS | id:11 は type:logs, `{exporter="OTLP"}` (LogQL label selector)。id:12 は type:table, `{exporter="OTLP"} |= "api_request" | json ...` (LogQL with label selector + json parsing) |
| 7 | datasource uid ベース参照 | PASS | 全 Prometheus パネルで uid:"prometheus"、全 Loki パネルで uid:"loki" を確認 |
| 8 | datasources.yaml に uid 追加 | PASS | Prometheus: uid: prometheus, Loki: uid: loki を確認 |
| 9 | JSON 有効性 | PASS | `jq .` でパース成功を独立検証 |

**Evaluator フィードバック:**
全9条件を満たしている。パネル構成、クエリ、datasource 参照、設定値の全てを独自に jq で抽出して検証した。Generator の自己評価で懸念されていた Table パネルの LogQL クエリについては、LogQL 構文として有効な label selector + json パーサが含まれており、完了条件の範囲では問題なし（実環境での微調整は PoC スコープ外）。
