# Task: verification

## 概要

E2E 検証手順を文書化し、PoC 全体の README を作成する。実際の docker compose up やテレメトリ送信テストは実行しない（Docker環境の有無が不明なため）。ユーザーが自分で検証できる手順書と、検証を自動化するヘルパースクリプトを作成する。

## 要求仕様（関連部分）

- プロジェクトルートに README.md を作成（概要、アーキテクチャ図、前提条件、クイックスタート、ディレクトリ構成、PII除外ポリシー、検証手順、社内展開に向けて）
- scripts/verify.sh を作成（各コンポーネントのヘルスチェック自動化）
- 実際のDocker起動・テレメトリ送信テストは実行しない

## 前提（前タスクの成果）

### Task 01: Infrastructure
- docker-compose.yml: otel-collector, prometheus, loki, grafana の4サービス
- OTel Collector: OTLP受信 → PII除去 → Prometheus/Loki転送
- Grafana: localhost:3000 (匿名Admin)

### Task 02: Claude Code Config
- claude-code-settings/settings.json: OTel 設定テンプレート
- claude-code-settings/managed-settings.json: 企業配布用
- claude-code-settings/README.md: 適用方法・環境変数説明

### Task 03: Grafana Dashboards
- grafana/dashboards/claude-code-overview.json: 12パネルのダッシュボード
- datasources.yaml に uid 追加済み

## ステータス

- [x] 完了条件合意
- [x] 実装完了
- [x] 評価合格

## 完了条件

### Generator 提案

1. プロジェクトルートに `README.md` が存在し、以下の全セクションを含むこと:
   - 概要（PoC の目的）
   - テキストベースのアーキテクチャ図（Claude Code → OTel Collector → Prometheus/Loki → Grafana の流れ）
   - 前提条件（Docker, Docker Compose, Claude Code）
   - クイックスタート（4ステップ: docker compose up, settings適用, テレメトリ生成, Grafana確認）
   - ディレクトリ構成（各ファイル・ディレクトリの説明）
   - PII 除外ポリシー（Claude Code側 + OTel Collector側の多層防御の説明）
   - 検証手順（各コンポーネントの個別確認方法）
   - 社内展開に向けて（認証追加、TLS、永続ストレージ、アラート設定等）
2. `scripts/verify.sh` が存在し、実行権限が付与されていること
3. `scripts/verify.sh` が以下の確認を含むこと:
   - docker compose ps による起動状態確認
   - OTel Collector のヘルスチェック
   - Prometheus のヘルスチェック（curl localhost:9090/-/healthy）
   - Loki のヘルスチェック（curl localhost:3100/ready）
   - Grafana のヘルスチェック（curl localhost:3000/api/health）
   - Grafana ダッシュボードの存在確認（curl localhost:3000/api/dashboards/uid/claude-code-overview）
4. `scripts/verify.sh` の出力が成功/失敗を視覚的に判別できること（色付きまたは記号による表示）
5. README.md 内のパス・ポート番号・環境変数が、既存の設定ファイル（docker-compose.yml, otel-collector-config.yaml, settings.json）と整合していること

### Evaluator 修正

**承認する条件:**
- 条件1: README.md の8セクション要求は仕様に直接対応しており妥当。検証可能。
- 条件2: ファイル存在と実行権限は客観的に確認可能。妥当。
- 条件3: 6つのチェック項目は仕様のリストと一致。妥当。
- 条件4: 視覚的判別はスクリプトのユーザビリティとして妥当。
- 条件5: 整合性チェックはドキュメント品質の基本要件。妥当。

**修正を求める条件:**
- 条件3の「OTel Collector のヘルスチェック」: 具体的なエンドポイント/方法が未記載。OTel Collector には標準の `/health` エンドポイントがないため、何をもってヘルスチェックとするか明確にすべき（例: ポート13133のヘルスチェック拡張、またはポート4317への接続確認）。

**追加を求める条件:**
- 条件6: `scripts/verify.sh` が `set -euo pipefail` または同等のエラーハンドリングを含み、curl失敗時にスクリプト全体が即座にクラッシュせず全チェックを実行した上で最終結果をサマリー表示すること。検証スクリプトとして、一部のサービスがダウンしていても残りのチェックを続行する動作は必須。

**削除を求める条件:**
- なし

### 合意済み完了条件

1. プロジェクトルートに `README.md` が存在し、以下の全セクションを含むこと:
   - 概要（PoC の目的）
   - テキストベースのアーキテクチャ図（Claude Code → OTel Collector → Prometheus/Loki → Grafana の流れ）
   - 前提条件（Docker, Docker Compose, Claude Code）
   - クイックスタート（4ステップ: docker compose up, settings適用, テレメトリ生成, Grafana確認）
   - ディレクトリ構成（各ファイル・ディレクトリの説明）
   - PII 除外ポリシー（Claude Code側 + OTel Collector側の多層防御の説明）
   - 検証手順（各コンポーネントの個別確認方法）
   - 社内展開に向けて（認証追加、TLS、永続ストレージ、アラート設定等）
2. `scripts/verify.sh` が存在し、実行権限が付与されていること
3. `scripts/verify.sh` が以下の確認を含むこと:
   - docker compose ps による起動状態確認
   - OTel Collector のヘルスチェック（ポート13133の health_check 拡張エンドポイント、またはポート4317/4318への接続確認）
   - Prometheus のヘルスチェック（curl localhost:9090/-/healthy）
   - Loki のヘルスチェック（curl localhost:3100/ready）
   - Grafana のヘルスチェック（curl localhost:3000/api/health）
   - Grafana ダッシュボードの存在確認（curl localhost:3000/api/dashboards/uid/claude-code-overview）
4. `scripts/verify.sh` の出力が成功/失敗を視覚的に判別できること（色付きまたは記号による表示）
5. README.md 内のパス・ポート番号・環境変数が、既存の設定ファイル（docker-compose.yml, otel-collector-config.yaml, settings.json）と整合していること
6. `scripts/verify.sh` は一部のチェックが失敗しても残りのチェックを続行し、最終的にサマリーを表示すること（即座にクラッシュしない設計）

## 作業ログ

### Iteration 1

**実施内容:**
- `README.md` を新規作成（概要、アーキテクチャ図、前提条件、クイックスタート、ディレクトリ構成、PII除外ポリシー、検証手順、社内展開に向けて の8セクション）
- `scripts/verify.sh` を新規作成（6項目のヘルスチェック、色付き出力、サマリー表示、実行権限付与）
- `otel-collector/otel-collector-config.yaml` に `health_check` 拡張を追加（ポート13133）
- `docker-compose.yml` に OTel Collector のポート13133 を追加

**自己評価:**
- README.md のパス・ポート番号は docker-compose.yml, otel-collector-config.yaml, settings.json と照合済み
- verify.sh は `set -uo pipefail` を使用しつつ、各チェックでエラーを捕捉して続行する設計。`set -e` は意図的に外している（一部失敗時に全チェックを続行するため）
- OTel Collector の health_check 拡張の追加は既存インフラの変更になるが、verify.sh から確認可能にするために必要な変更
- 懸念: `docker compose ps --format json` の出力形式は Docker Compose のバージョンによって異なる可能性がある

**Evaluator 判定:** PASS

**個別判定:**

| # | 完了条件 | 判定 | 根拠 |
|---|---------|------|------|
| 1 | README.md に8セクション | PASS | 概要、アーキテクチャ図、前提条件、クイックスタート、ディレクトリ構成、PII除外ポリシー、検証手順、社内展開に向けて の全8セクションが存在。各セクションの内容も要求を満たしている。 |
| 2 | verify.sh の存在と実行権限 | PASS | `scripts/verify.sh` が存在し、パーミッション `-rwxr-xr-x` を確認。 |
| 3 | verify.sh に6項目のチェック | PASS | docker compose ps (L53)、OTel Collector :13133 (L71)、Prometheus :9090/-/healthy (L81)、Loki :3100/ready (L91)、Grafana :3000/api/health (L101)、ダッシュボード uid/claude-code-overview (L111) の6チェックを確認。 |
| 4 | 視覚的な成功/失敗判別 | PASS | GREEN/RED 色コード + `[PASS]`/`[FAIL]` 記号。非ターミナル環境では色を無効化する分岐あり (L11-23)。 |
| 5 | パス・ポート・環境変数の整合性 | PASS | ポート4317/4318/13133/9090/3100/3000、PII属性3種(user.email/account_uuid/account_id)、OTEL_METRICS_INCLUDE_ACCOUNT_UUID=false、エクスポート間隔(60000ms/5000ms) がすべて設定ファイルと一致。 |
| 6 | 部分失敗時の続行とサマリー | PASS | `set -uo pipefail` (set -e なし)、各curl に `\|\| echo "000"` / `\|\| true` でエラー捕捉。全チェック実行後にPASS/FAILカウントのサマリー表示 (L121-139)。 |

**Evaluator フィードバック:**
全6条件を満たしている。付随変更として otel-collector-config.yaml への health_check 拡張追加と docker-compose.yml へのポート13133追加は、verify.sh のヘルスチェックに必要な変更であり妥当。README.md は既存の全設定ファイルとの整合性が取れており、クイックスタートから検証手順まで一貫した手順書として機能する。
