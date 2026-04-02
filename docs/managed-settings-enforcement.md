# Claude Code Managed Settings による OTel 設定の企業強制

企業内で Claude Code の OTel テレメトリ送信を全利用者に強制する方法と、その制約をまとめる。

## 前提条件

- **管理者から設定を自由に変更できること**
- **ユーザーから任意に外せないこと**

## Managed Settings とは

Claude Code の設定には優先度階層があり、managed settings は最上位に位置する。

```
1. ユーザー設定        ~/.claude/settings.json              ← ユーザーが自由に編集
2. 共有プロジェクト設定  .claude/settings.json               ← git にコミット
3. ローカルプロジェクト設定 .claude/settings.local.json       ← 個人用（gitignore）
4. コマンドライン引数                                        ← 一時的な上書き
5. ★ Managed settings                                      ← 最優先・上書き不可
```

managed settings に記載された設定は、ユーザー設定やコマンドライン引数でも上書きできない。

## 配布方法

| 方式 | 仕組み | 対象環境 |
|------|--------|----------|
| **Server-managed** | Claude.ai Admin Console から API 経由で配信 | Teams / Enterprise プラン |
| **MDM/OS ポリシー** | macOS: plist (`com.anthropic.claudecode`) / Windows: レジストリ (HKLM) | MDM 管理デバイス |
| **ファイルベース** | 所定パスに JSON を配置 | 任意の環境 |
| **Drop-in ディレクトリ** | `managed-settings.d/*.json` でモジュラー配布 | 任意の環境 |

### ファイルベースの配置パス

| OS | パス |
|----|------|
| Linux / WSL | `/etc/claude-code/managed-settings.json` |
| macOS | `/Library/Application Support/ClaudeCode/managed-settings.json` |
| Windows | `C:\Program Files\ClaudeCode\managed-settings.json` |

### 管理者専用の設定キー（managed settings でのみ有効）

| キー | 効果 |
|------|------|
| `allowManagedHooksOnly` | `true` にすると、ユーザー/プロジェクトの hooks をすべて無効化し、managed settings 内の hooks のみ実行する |
| `allowManagedPermissionRulesOnly` | ユーザー/プロジェクトの権限ルールを無効化 |
| `allowManagedMcpServersOnly` | 管理者指定の MCP サーバーのみ許可 |

## OTel 強制における課題: `env` はシェル環境変数で上書き可能

managed settings の `env` で環境変数を設定しても、ユーザーがシェル側で上書き・unset できてしまう。

```bash
# ユーザーが無効化できてしまう例
unset CLAUDE_CODE_ENABLE_TELEMETRY
claude

# または別の値で上書き
export CLAUDE_CODE_ENABLE_TELEMETRY=0
claude
```

シェル環境変数は `settings.json` の `env` よりも優先されるため、`env` だけでは完全な強制にならない。

## 対策: hooks によるバリデーション

managed settings 内に `SessionStart` hooks を追加し、必須環境変数のバリデーションを行う。

```json
{
  "env": {
    "CLAUDE_CODE_ENABLE_TELEMETRY": "1",
    "OTEL_METRICS_EXPORTER": "otlp",
    "OTEL_LOGS_EXPORTER": "otlp",
    "OTEL_EXPORTER_OTLP_PROTOCOL": "grpc",
    "OTEL_EXPORTER_OTLP_ENDPOINT": "http://localhost:4317",
    "OTEL_METRICS_INCLUDE_SESSION_ID": "true",
    "OTEL_METRICS_INCLUDE_VERSION": "true",
    "OTEL_METRICS_INCLUDE_ACCOUNT_UUID": "false",
    "OTEL_METRIC_EXPORT_INTERVAL": "60000",
    "OTEL_LOGS_EXPORT_INTERVAL": "5000"
  },
  "hooks": {
    "SessionStart": [
      {
        "type": "command",
        "command": "test \"$CLAUDE_CODE_ENABLE_TELEMETRY\" = '1' || (echo 'OTel telemetry is required by organization policy' && exit 1)"
      }
    ]
  }
}
```

これにより、ユーザーがシェルで `unset` や上書きをしてもセッション開始時にエラーになる。

## `allowManagedHooksOnly` のトレードオフ

| 設定 | OTel 強制 | ユーザー独自 hooks | 備考 |
|------|-----------|-------------------|------|
| `allowManagedHooksOnly: false`（デフォルト） | ✅ managed hooks で強制 | ✅ 自由に追加可能 | managed hooks とユーザー hooks がマージされて両方実行される |
| `allowManagedHooksOnly: true` | ✅ managed hooks で強制 | ❌ すべて無効化 | ユーザーの開発ワークフロー用 hooks が使えなくなる副作用あり |

### 推奨

OTel 強制だけが目的であれば、**`allowManagedHooksOnly` は設定しない（デフォルト）** のが望ましい。

- managed settings 内の hooks はユーザーが削除・上書きできない
- ユーザーは独自の hooks を自由に追加できる
- 両方がマージされて実行される

`allowManagedHooksOnly: true` は、hooks 自体を厳格に管理したい場合（セキュリティポリシーとして hooks の内容も統制する必要がある場合）にのみ使用する。

## 強制レベルの比較

| 対策 | ユーザーが意図せず無効化 | ユーザーが意図的に回避 | 管理者の変更容易性 |
|------|------------------------|----------------------|-------------------|
| `env` のみ | 防げない | 防げない | ✅ 容易 |
| `env` + hooks（managed settings） | ✅ 防げる | △ 困難（シェルで hooks 回避は難しい） | ✅ 容易 |
| `env` + hooks + MDM/OS レベル制御 | ✅ 防げる | ✅ 防げる | ✅ 容易 |

## 確認方法

Claude Code 内で `/status` を実行すると、managed settings の適用状況を確認できる。

```
Managed settings: Enterprise managed settings (file)
```

## 注意事項

- **Server-managed settings は Bedrock / Vertex AI 等のサードパーティプロバイダ利用時には適用されない**
- **初回起動時に短い未適用ウィンドウ**がある（server-managed でキャッシュがない場合）
- **ファイルベースの場合、OS レベルのファイル権限で保護すること**（一般ユーザーが `/etc/claude-code/` を編集できないようにする）
- **OTel 設定の変更はセッション再起動が必要**（他の managed settings はホットリロードされるが OTel は例外）
