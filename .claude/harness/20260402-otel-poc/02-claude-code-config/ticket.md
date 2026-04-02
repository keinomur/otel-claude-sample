# Task: claude-code-config

## 概要

Claude Code の OTel 設定ファイルを作成する。PIIを除外しつつ、取得可能な情報の全量をOTel Collectorに送信する設定。

## 要求仕様（関連部分）

- Claude Code から OTel で取得可能な情報の全量を取得したいが、PII に関わる部分のみ除外したい
- 収集情報と個人を紐づけないことで、PoC後の社内展開時のユーザからのハレーションを防ぐ

## 前提（Task 01 の成果）

- OTel Collector が localhost:4317 (gRPC) / localhost:4318 (HTTP) で OTLP を受信
- OTel Collector 側でも user.email, user.account_uuid, user.account_id を processor で削除済み

## ステータス

- [x] 完了条件合意
- [x] 実装完了
- [x] 評価合格

## 完了条件

### Generator 提案

1. `claude-code-settings/settings.json` が存在し、有効な JSON であること
2. `settings.json` の `env` オブジェクトに以下の環境変数が正確に設定されていること:
   - `CLAUDE_CODE_ENABLE_TELEMETRY`: "1"
   - `OTEL_METRICS_EXPORTER`: "otlp"
   - `OTEL_LOGS_EXPORTER`: "otlp"
   - `OTEL_EXPORTER_OTLP_PROTOCOL`: "grpc"
   - `OTEL_EXPORTER_OTLP_ENDPOINT`: "http://localhost:4317"
   - `OTEL_METRICS_INCLUDE_SESSION_ID`: "true"
   - `OTEL_METRICS_INCLUDE_VERSION`: "true"
   - `OTEL_METRICS_INCLUDE_ACCOUNT_UUID`: "false"
   - `OTEL_METRIC_EXPORT_INTERVAL`: "60000"
   - `OTEL_LOGS_EXPORT_INTERVAL`: "5000"
3. `settings.json` に `OTEL_LOG_USER_PROMPTS` と `OTEL_LOG_TOOL_DETAILS` が含まれないこと（PII 除外のため意図的にデフォルト無効のまま）
4. `claude-code-settings/managed-settings.json` が存在し、`settings.json` と同じ `env` 設定を持つこと
5. `claude-code-settings/README.md` が存在し、以下の内容を含むこと:
   - `~/.claude/settings.json` へのコピーによる適用方法
   - managed settings としての配布方法
   - 各環境変数の意味の説明
   - PII 除外に関する説明（どの変数が何を防いでいるか）
   - `OTEL_RESOURCE_ATTRIBUTES` によるカスタム属性追加の方法

### Evaluator 修正

**承認する条件:**
- 条件1: 検証可能かつ基本的な品質保証として妥当
- 条件2: 環境変数リストが要求仕様と一致しており、値も具体的で検証可能
- 条件3: PII 除外の意図を「含まれないこと」で検証する方針は明確で良い
- 条件4: managed-settings.json の存在と同一性の検証として妥当

**修正を求める条件:**
- 条件4: 「同じ env 設定を持つこと」だけでなく、`managed-settings.json` が有効な JSON であることも明示すべき（settings.json には条件1で JSON 検証があるが、managed-settings.json にはない）
- 条件5: README.md の各サブ項目について、単に「含む」ではなく最低限の具体性を追加すべき。特に「各環境変数の意味の説明」は全10変数について個別に説明があることを条件とする

**追加を求める条件:**
- 条件6（新規）: README.md に `OTEL_LOG_USER_PROMPTS` と `OTEL_LOG_TOOL_DETAILS` を意図的に設定していない理由が明記されていること（PII 除外ポリシーの根拠として重要。settings.json に含まれない以上、README で補足しなければ設定意図が後任者に伝わらない）

**削除を求める条件:**
- なし

### 合意済み完了条件

1. `claude-code-settings/settings.json` が存在し、有効な JSON であること
2. `settings.json` の `env` オブジェクトに以下の環境変数が正確に設定されていること:
   - `CLAUDE_CODE_ENABLE_TELEMETRY`: "1"
   - `OTEL_METRICS_EXPORTER`: "otlp"
   - `OTEL_LOGS_EXPORTER`: "otlp"
   - `OTEL_EXPORTER_OTLP_PROTOCOL`: "grpc"
   - `OTEL_EXPORTER_OTLP_ENDPOINT`: "http://localhost:4317"
   - `OTEL_METRICS_INCLUDE_SESSION_ID`: "true"
   - `OTEL_METRICS_INCLUDE_VERSION`: "true"
   - `OTEL_METRICS_INCLUDE_ACCOUNT_UUID`: "false"
   - `OTEL_METRIC_EXPORT_INTERVAL`: "60000"
   - `OTEL_LOGS_EXPORT_INTERVAL`: "5000"
3. `settings.json` に `OTEL_LOG_USER_PROMPTS` と `OTEL_LOG_TOOL_DETAILS` が含まれないこと（PII 除外のため意図的にデフォルト無効のまま）
4. `claude-code-settings/managed-settings.json` が存在し、有効な JSON であり、`settings.json` と同じ `env` 設定を持つこと
5. `claude-code-settings/README.md` が存在し、以下の内容を含むこと:
   - `~/.claude/settings.json` へのコピーによる適用方法
   - managed settings としての配布方法（managed-settings.json の説明）
   - 全10変数について個別に説明があること
   - PII 除外に関する説明（どの変数が何を防いでいるか）
   - `OTEL_RESOURCE_ATTRIBUTES` によるカスタム属性追加の方法
6. README.md に `OTEL_LOG_USER_PROMPTS` と `OTEL_LOG_TOOL_DETAILS` を意図的に設定していない理由が明記されていること（PII 除外ポリシーの根拠として、設定意図が後任者に伝わるようにする）

## 作業ログ

### Iteration 1

**実施内容:**
- `claude-code-settings/settings.json` を作成（10個の環境変数を env に設定）
- `claude-code-settings/managed-settings.json` を作成（settings.json と同一内容）
- `claude-code-settings/README.md` を作成（適用方法、全10変数の個別説明、PII除外ポリシー、未設定変数の理由、OTEL_RESOURCE_ATTRIBUTES の説明を含む）
- JSON バリデーション・内容一致・PII 変数除外を自動検証済み

**自己評価:**
- 全6条件を満たしていると判断
- 懸念点: managed-settings.json の配布先パスは Linux/macOS のみ記載。Windows のパスは省略した（PoC 環境が WSL2/Linux のため）

**Evaluator 判定:** PASS

**個別判定:**

| # | 完了条件 | 判定 | 根拠 |
|---|---------|------|------|
| 1 | settings.json が存在し有効な JSON | PASS | `json.load()` で正常にパース可能 |
| 2 | env に全10変数が正確に設定 | PASS | 全10変数のキー・値を一つずつ照合し完全一致を確認。余分な変数もなし（len=10） |
| 3 | OTEL_LOG_USER_PROMPTS, OTEL_LOG_TOOL_DETAILS が含まれない | PASS | env オブジェクトに両キーが存在しないことを確認 |
| 4 | managed-settings.json が有効な JSON かつ settings.json と同一 env | PASS | `json.load()` でパース可能、`settings == managed` で完全一致を確認 |
| 5 | README.md に必須5項目を含む | PASS | (a) `~/.claude/settings.json` へのコピーコマンドあり (b) `/etc/claude/managed-settings.json` への配布方法あり (c) 全10変数が個別にテーブル行で説明あり (d) `OTEL_METRICS_INCLUDE_ACCOUNT_UUID` の PII 除外説明あり (e) `OTEL_RESOURCE_ATTRIBUTES` のカスタム属性追加方法あり |
| 6 | OTEL_LOG_USER_PROMPTS と OTEL_LOG_TOOL_DETAILS の未設定理由が明記 | PASS | 「意図的に設定していない環境変数」セクションで両変数の未設定理由を具体的に記載（プロンプト内容の漏洩リスク、ソースコード・ファイル内容の漏洩リスク） |

**Evaluator フィードバック:**
全6条件を満たしている。Generator の懸念点として挙げられた Windows パスの省略については、PoC 環境が WSL2/Linux であることが前提に明記されており、現スコープでは問題ない。README の構成は論理的で、PII 除外ポリシーの記述は後任者にとって十分理解可能な水準にある。
