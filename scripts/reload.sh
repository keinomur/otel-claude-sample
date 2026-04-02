#!/usr/bin/env bash
#
# reload.sh - 設定変更後の再起動スクリプト
#
# 設定ファイル変更後に必要な再起動処理をまとめて実行する。
# 引数なしで全サービス、引数ありで指定サービスのみ再起動する。
#
# Usage:
#   ./scripts/reload.sh                      # 全サービス再起動
#   ./scripts/reload.sh otel-collector       # OTel Collector のみ
#   ./scripts/reload.sh prometheus           # Prometheus のみ
#   ./scripts/reload.sh grafana              # Grafana のみ（ダッシュボード変更時）
#   ./scripts/reload.sh otel-collector grafana  # 複数指定

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
cd "$PROJECT_DIR"

# --- 色定義 ---
if [ -t 1 ]; then
    GREEN='\033[0;32m'
    RED='\033[0;31m'
    YELLOW='\033[0;33m'
    BOLD='\033[1m'
    RESET='\033[0m'
else
    GREEN=''
    RED=''
    YELLOW=''
    BOLD=''
    RESET=''
fi

# --- どのサービスを再起動するか ---
if [ $# -eq 0 ]; then
    SERVICES=(otel-collector prometheus loki grafana)
    echo -e "${BOLD}全サービスを再起動します${RESET}"
else
    SERVICES=("$@")
    echo -e "${BOLD}指定サービスを再起動: ${SERVICES[*]}${RESET}"
fi

# --- 再起動（docker compose restart ではなく recreate で設定変更を反映） ---
echo ""
echo -e "${YELLOW}docker-compose.yml や設定ファイルの変更を反映するため --force-recreate を使用${RESET}"
echo ""

docker compose up -d --force-recreate "${SERVICES[@]}" 2>&1

# --- 起動待ち ---
echo ""
echo -e "${BOLD}起動を待っています...${RESET}"

MAX_WAIT=30
ELAPSED=0
while [ $ELAPSED -lt $MAX_WAIT ]; do
    RUNNING=$(docker compose ps --format json 2>/dev/null | grep -c '"running"' || true)
    if [ "$RUNNING" -ge 4 ]; then
        break
    fi
    sleep 2
    ELAPSED=$((ELAPSED + 2))
done

# --- 検証 ---
echo ""
exec "$SCRIPT_DIR/verify.sh"
