# Task: infrastructure

## 概要

Docker Compose で OTel Collector, Prometheus, Loki, Grafana を一括起動するインフラ基盤を構築する。`docker compose up -d` 一発で全コンポーネントが動作し、OTel Collector が OTLP でテレメトリを受信して Prometheus/Loki に転送、Grafana がデータソースとしてプロビジョニングされている状態を実現する。

## 要求仕様（関連部分）

- `docker compose up -d` で全コンポーネントが起動できること
- OTel Collector が OTLP/gRPC (:4317) と OTLP/HTTP (:4318) でテレメトリを受信できること
- OTel Collector の processor で PII フィールド (user.email, user.account_uuid, user.account_id) を削除すること
- Prometheus が remote write receiver モードでメトリクスを受信すること
- Loki がログを受信すること
- Grafana がデータソースとして Prometheus + Loki にプリプロビジョニングされていること
- .gitignore が適切に設定されていること

## ステータス

- [x] 完了条件合意
- [x] 実装完了
- [x] 評価合格

## 完了条件

### Generator 提案

1. プロジェクトルートに `docker-compose.yml` が存在し、otel-collector, prometheus, loki, grafana の4サービスと otel-network が定義されていること
2. `docker-compose.yml` の各サービスが仕様通りのイメージ、ポート、ボリュームマウント、環境変数を持つこと
3. `otel-collector/otel-collector-config.yaml` が存在し、otlp receiver (gRPC:4317, HTTP:4318)、attributes/remove-pii processor (user.email, user.account_uuid, user.account_id を delete)、batch processor、prometheusremotewrite exporter、loki exporter が定義されていること
4. service pipelines で metrics パイプラインと logs パイプラインが正しく構成されていること
5. `prometheus/prometheus.yml` が存在し、scrape_interval: 15s が設定されていること。docker-compose.yml の prometheus サービスに `--web.enable-remote-write-receiver` フラグが command で指定されていること
6. `loki/loki-config.yaml` が存在し、auth_enabled: false、filesystem storage、reject_old_samples: true (max_age: 168h) が設定されていること
7. `grafana/provisioning/datasources/datasources.yaml` が存在し、Prometheus (http://prometheus:9090, isDefault: true) と Loki (http://loki:3100) のデータソースが定義されていること
8. `grafana/provisioning/dashboards/dashboards.yaml` が存在し、ダッシュボード JSON の読み込み先が `/var/lib/grafana/dashboards/` に設定されていること
9. `.gitignore` が存在し、データボリュームディレクトリ、OS ファイル、IDE ファイルが除外対象になっていること
10. `docker compose config` がエラーなく実行できること（YAML 構文の妥当性）

### Evaluator 修正

**承認する条件:**
- 条件1: サービス名とネットワーク名の存在確認として検証可能。OK
- 条件3: OTel Collector の設定コンポーネントが具体的に列挙されており検証可能。OK
- 条件5: Prometheus 設定と command フラグの確認として検証可能。OK
- 条件6: Loki 設定値が具体的で検証可能。OK
- 条件7: Grafana データソース設定が具体的で検証可能。OK
- 条件8: ダッシュボードプロビジョニング設定として検証可能。OK
- 条件9: .gitignore の内容確認として検証可能。OK

**修正を求める条件:**
- 条件2: 「仕様通りの」が曖昧かつ条件3-9と大幅に重複する。条件2を以下に修正する: 「`docker-compose.yml` で (a) grafana サービスに depends_on: prometheus, loki が設定されていること、(b) named volumes (prometheus-data, loki-data, grafana-data) がトップレベルで定義されていること、(c) grafana サービスに GF_AUTH_ANONYMOUS_ENABLED=true と GF_AUTH_ANONYMOUS_ORG_ROLE=Admin の環境変数が設定されていること、(d) grafana サービスに dashboards JSON マウント (`./grafana/dashboards/:/var/lib/grafana/dashboards/`) が設定されていること」
- 条件4: 「正しく構成されている」を具体化する。「metrics pipeline: receivers=[otlp], processors=[attributes/remove-pii, batch], exporters=[prometheusremotewrite]。logs pipeline: receivers=[otlp], processors=[attributes/remove-pii, batch], exporters=[loki]」と明示する
- 条件10: Docker 環境依存のため、実行可能であれば実施するが、Docker が利用不可の場合は YAML lint 等の代替手段で構文妥当性を確認する、と条件を緩和する

**追加を求める条件:**
- なし（条件2の修正で網羅性の懸念は解消される）

**削除を求める条件:**
- なし

### 合意済み完了条件

1. プロジェクトルートに `docker-compose.yml` が存在し、otel-collector, prometheus, loki, grafana の4サービスと otel-network が定義されていること
2. `docker-compose.yml` で (a) grafana サービスに depends_on: prometheus, loki が設定されていること、(b) named volumes (prometheus-data, loki-data, grafana-data) がトップレベルで定義されていること、(c) grafana サービスに GF_AUTH_ANONYMOUS_ENABLED=true と GF_AUTH_ANONYMOUS_ORG_ROLE=Admin の環境変数が設定されていること、(d) grafana サービスに dashboards JSON マウント (`./grafana/dashboards/:/var/lib/grafana/dashboards/`) が設定されていること
3. `otel-collector/otel-collector-config.yaml` が存在し、otlp receiver (gRPC:4317, HTTP:4318)、attributes/remove-pii processor (user.email, user.account_uuid, user.account_id を delete)、batch processor、prometheusremotewrite exporter、loki exporter が定義されていること
4. service pipelines で metrics pipeline: receivers=[otlp], processors=[attributes/remove-pii, batch], exporters=[prometheusremotewrite]。logs pipeline: receivers=[otlp], processors=[attributes/remove-pii, batch], exporters=[loki] が構成されていること
5. `prometheus/prometheus.yml` が存在し、scrape_interval: 15s が設定されていること。docker-compose.yml の prometheus サービスに `--web.enable-remote-write-receiver` フラグが command で指定されていること
6. `loki/loki-config.yaml` が存在し、auth_enabled: false、filesystem storage、reject_old_samples: true (max_age: 168h) が設定されていること
7. `grafana/provisioning/datasources/datasources.yaml` が存在し、Prometheus (http://prometheus:9090, isDefault: true) と Loki (http://loki:3100) のデータソースが定義されていること
8. `grafana/provisioning/dashboards/dashboards.yaml` が存在し、ダッシュボード JSON の読み込み先が `/var/lib/grafana/dashboards/` に設定されていること
9. `.gitignore` が存在し、データボリュームディレクトリ、OS ファイル、IDE ファイルが除外対象になっていること
10. `docker compose config` がエラーなく実行できること（YAML 構文の妥当性）。Docker が利用不可の場合は YAML lint 等の代替手段で構文妥当性を確認する

## 作業ログ

### Iteration 1

**実施内容:**
- `docker-compose.yml` を作成: 4サービス (otel-collector, prometheus, loki, grafana) + 3 named volumes + otel-network
- `otel-collector/otel-collector-config.yaml` を作成: OTLP receiver, attributes/remove-pii processor, batch processor, prometheusremotewrite/loki exporter, metrics/logs pipelines
- `prometheus/prometheus.yml` を作成: scrape_interval: 15s
- `loki/loki-config.yaml` を作成: auth_enabled: false, filesystem storage, tsdb store, reject_old_samples: true (168h)
- `grafana/provisioning/datasources/datasources.yaml` を作成: Prometheus (isDefault: true) + Loki
- `grafana/provisioning/dashboards/dashboards.yaml` を作成: /var/lib/grafana/dashboards/ プロバイダー
- `grafana/dashboards/.gitkeep` を作成: Task 03 用の空ディレクトリ
- `.gitignore` を作成: データボリューム、OS ファイル、IDE ファイル除外
- `docker compose config` で YAML 構文妥当性を確認済み

**自己評価:**
- 全条件1-10を満たしていると判断
- 懸念点: .gitignore のデータボリュームディレクトリ除外パターンが `**/data/` と汎用的であるが、named volumes を使用しているためローカルにデータディレクトリが作成されることは通常ないため問題ないと考える

**Evaluator 判定:** PASS

**個別判定:**

| # | 完了条件 | 判定 | 根拠 |
|---|---------|------|------|
| 1 | docker-compose.yml に 4 サービス + otel-network | PASS | otel-collector, prometheus, loki, grafana の 4 サービスと otel-network ネットワークが定義されていることを確認 |
| 2 | depends_on, named volumes, env vars, dashboards mount | PASS | (a) grafana に depends_on: prometheus, loki あり (b) prometheus-data, loki-data, grafana-data がトップレベルで定義 (c) GF_AUTH_ANONYMOUS_ENABLED=true, GF_AUTH_ANONYMOUS_ORG_ROLE=Admin あり (d) ./grafana/dashboards/:/var/lib/grafana/dashboards/ マウントあり |
| 3 | OTel Collector 設定コンポーネント | PASS | otlp receiver (gRPC:4317, HTTP:4318), attributes/remove-pii processor (3 keys delete), batch processor, prometheusremotewrite exporter, loki exporter すべて確認 |
| 4 | service pipelines 構成 | PASS | metrics: receivers=[otlp], processors=[attributes/remove-pii, batch], exporters=[prometheusremotewrite]。logs: receivers=[otlp], processors=[attributes/remove-pii, batch], exporters=[loki] を確認 |
| 5 | Prometheus 設定 + remote-write-receiver フラグ | PASS | scrape_interval: 15s 確認。command に --web.enable-remote-write-receiver 確認 |
| 6 | Loki 設定 | PASS | auth_enabled: false, filesystem storage (chunks_directory, rules_directory), reject_old_samples: true, reject_old_samples_max_age: 168h 確認 |
| 7 | Grafana datasources | PASS | Prometheus (http://prometheus:9090, isDefault: true) と Loki (http://loki:3100) 確認 |
| 8 | Grafana dashboards provider | PASS | path: /var/lib/grafana/dashboards/ 確認 |
| 9 | .gitignore | PASS | **/data/ (データボリューム), .DS_Store/Thumbs.db (OS), .idea/.vscode/*.swp/*.swo/*~ (IDE) 確認 |
| 10 | YAML 構文妥当性 | PASS | `docker compose config` がエラーなく完了 |

**Evaluator フィードバック:**
全 10 条件を満たしている。各ファイルを直接読み取り、設定値・構造を個別に検証した。`docker compose config` による構文妥当性も確認済み。特記事項なし。

