# Claude Code OTel 設定テンプレート

Claude Code の OpenTelemetry (OTel) テレメトリ設定テンプレート。PII を除外しつつ、取得可能なメトリクス・ログの全量を OTel Collector に送信する。

## 適用方法

### 個人利用（settings.json をコピー）

`settings.json` の内容を `~/.claude/settings.json` にコピーする。既存の `settings.json` がある場合は、`env` キーの内容をマージする。

```bash
# 新規の場合
cp settings.json ~/.claude/settings.json

# 既存の settings.json がある場合は手動でマージ
# ~/.claude/settings.json の "env" オブジェクトにテンプレートの値を追加する
```

### 企業配布（managed-settings.json）

`managed-settings.json` は Claude Code の managed settings 機能で利用する。管理者がユーザーに対して設定を強制適用する場合に使用する。

配布先: `/etc/claude/managed-settings.json`（Linux / macOS）

```bash
sudo mkdir -p /etc/claude
sudo cp managed-settings.json /etc/claude/managed-settings.json
```

managed settings に記載された設定はユーザーが上書きできない。OTel 送信を組織全体で統一する場合に適している。

## 環境変数の説明

### テレメトリ有効化

| 変数 | 値 | 説明 |
|------|-----|------|
| `CLAUDE_CODE_ENABLE_TELEMETRY` | `"1"` | Claude Code の OTel テレメトリ送信を有効にする。`"1"` で有効、未設定または `"0"` で無効。 |

### エクスポーター設定

| 変数 | 値 | 説明 |
|------|-----|------|
| `OTEL_METRICS_EXPORTER` | `"otlp"` | メトリクスのエクスポーターを OTLP に設定する。デフォルトは `none`（送信しない）。 |
| `OTEL_LOGS_EXPORTER` | `"otlp"` | ログのエクスポーターを OTLP に設定する。デフォルトは `none`（送信しない）。 |
| `OTEL_EXPORTER_OTLP_PROTOCOL` | `"grpc"` | OTLP エクスポーターの通信プロトコル。`grpc`（ポート4317）または `http/protobuf`（ポート4318）を指定できる。 |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | `"http://localhost:4317"` | OTLP エクスポーターの送信先エンドポイント。OTel Collector の gRPC 受信ポートを指定する。 |

### メトリクス属性

| 変数 | 値 | 説明 |
|------|-----|------|
| `OTEL_METRICS_INCLUDE_SESSION_ID` | `"true"` | メトリクスにセッション ID を属性として含める。セッション単位の分析を可能にする。 |
| `OTEL_METRICS_INCLUDE_VERSION` | `"true"` | メトリクスに Claude Code のバージョンを属性として含める。バージョン別の利用状況分析を可能にする。 |
| `OTEL_METRICS_INCLUDE_ACCOUNT_UUID` | `"false"` | メトリクスにアカウント UUID を属性として含めない。PII 除外のため `"false"` に設定。 |

### エクスポート間隔

| 変数 | 値 | 説明 |
|------|-----|------|
| `OTEL_METRIC_EXPORT_INTERVAL` | `"60000"` | メトリクスのエクスポート間隔（ミリ秒）。60000ms = 60秒ごとにメトリクスを送信する。 |
| `OTEL_LOGS_EXPORT_INTERVAL` | `"5000"` | ログのエクスポート間隔（ミリ秒）。5000ms = 5秒ごとにログを送信する。 |

## PII 除外ポリシー

この設定テンプレートは、収集情報と個人を紐づけないことを方針としている。以下の手段で PII を除外している。

### 設定で除外している情報

- **`OTEL_METRICS_INCLUDE_ACCOUNT_UUID`** を `"false"` に設定し、メトリクスからアカウント UUID を除外している。これにより、メトリクスデータから個人を特定できなくなる。

### 意図的に設定していない環境変数

以下の環境変数は、PII 保護の観点から**意図的に設定していない**（デフォルトの無効状態を維持している）:

- **`OTEL_LOG_USER_PROMPTS`**: ユーザーがClaude Code に入力したプロンプト（指示文）をログに含めるかを制御する。有効にするとユーザーの入力内容がそのままログに記録されるため、個人情報・機密情報が混入するリスクがある。PII 除外ポリシーに基づき、設定しない（デフォルト無効）ことでプロンプト内容の収集を防いでいる。

- **`OTEL_LOG_TOOL_DETAILS`**: Claude Code が使用したツール（ファイル読み書き、コマンド実行など）の詳細情報をログに含めるかを制御する。有効にするとファイルパス・ファイル内容・コマンド引数などがログに記録され、ソースコードや内部情報が漏洩するリスクがある。PII 除外ポリシーに基づき、設定しない（デフォルト無効）ことでツール詳細の収集を防いでいる。

これらを有効にしないことで、OTel Collector に送信されるデータにはユーザーの入力内容や作業中のコード内容が含まれず、利用統計のみを安全に収集できる。

### OTel Collector 側の補完

本テンプレートのクライアント側設定に加え、OTel Collector 側でも `user.email`、`user.account_uuid`、`user.account_id` をプロセッサーで削除する設定を行っている（Task 01 で構築済み）。クライアントとサーバーの二重防御により PII の漏洩を防いでいる。

## カスタム属性の追加（OTEL_RESOURCE_ATTRIBUTES）

`OTEL_RESOURCE_ATTRIBUTES` 環境変数を使用して、テレメトリデータにカスタムリソース属性を付与できる。チーム名やプロジェクト名など、組織固有の識別情報を追加する場合に利用する。

形式は `key=value` のカンマ区切り:

```bash
export OTEL_RESOURCE_ATTRIBUTES="team.name=platform,project.name=my-project,deployment.environment=production"
```

`settings.json` の `env` に追加する場合:

```json
{
  "env": {
    "OTEL_RESOURCE_ATTRIBUTES": "team.name=platform,project.name=my-project"
  }
}
```

この属性はメトリクス・ログの両方に自動的に付与される。集計・フィルタリングの軸として活用できる。

> 注意: `OTEL_RESOURCE_ATTRIBUTES` に個人を特定できる情報（メールアドレス、ユーザー名など）を含めないこと。PII 除外ポリシーに反する。
