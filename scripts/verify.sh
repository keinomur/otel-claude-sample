#!/usr/bin/env bash
#
# verify.sh - Claude Code OTel PoC 検証スクリプト
#
# 各コンポーネントのヘルスチェックを実行し、結果をサマリー表示する。
# 一部のチェックが失敗しても残りのチェックを続行する。

set -uo pipefail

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

# --- 結果カウンター ---
PASS_COUNT=0
FAIL_COUNT=0
RESULTS=()

# --- ヘルパー関数 ---
check_pass() {
    local name="$1"
    local detail="$2"
    PASS_COUNT=$((PASS_COUNT + 1))
    RESULTS+=("${GREEN}[PASS]${RESET} ${name}: ${detail}")
    echo -e "${GREEN}[PASS]${RESET} ${name}: ${detail}"
}

check_fail() {
    local name="$1"
    local detail="$2"
    FAIL_COUNT=$((FAIL_COUNT + 1))
    RESULTS+=("${RED}[FAIL]${RESET} ${name}: ${detail}")
    echo -e "${RED}[FAIL]${RESET} ${name}: ${detail}"
}

# --- チェック開始 ---
echo -e "${BOLD}=== Claude Code OTel PoC 検証 ===${RESET}"
echo ""

# 1. Docker Compose コンテナ起動状態
echo -e "${BOLD}--- コンテナ起動状態 ---${RESET}"
if docker compose ps --format json > /dev/null 2>&1; then
    RUNNING_SERVICES=$(docker compose ps --format json 2>/dev/null | grep -c '"running"' || true)
    EXPECTED_SERVICES=4
    if [ "$RUNNING_SERVICES" -ge "$EXPECTED_SERVICES" ]; then
        check_pass "Docker Compose" "${RUNNING_SERVICES}/${EXPECTED_SERVICES} サービスが running"
    else
        check_fail "Docker Compose" "${RUNNING_SERVICES}/${EXPECTED_SERVICES} サービスのみ running"
        echo ""
        echo "  起動状態の詳細:"
        docker compose ps 2>/dev/null | sed 's/^/  /'
    fi
else
    check_fail "Docker Compose" "docker compose ps の実行に失敗（Docker が起動していない可能性）"
fi
echo ""

# 2. OTel Collector ヘルスチェック
echo -e "${BOLD}--- OTel Collector ---${RESET}"
OTEL_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 http://localhost:13133/ 2>/dev/null || echo "000")
if [ "$OTEL_RESPONSE" = "200" ]; then
    check_pass "OTel Collector" "ヘルスチェック OK (HTTP ${OTEL_RESPONSE}, :13133)"
else
    check_fail "OTel Collector" "ヘルスチェック失敗 (HTTP ${OTEL_RESPONSE}, :13133)"
fi
echo ""

# 3. Prometheus ヘルスチェック
echo -e "${BOLD}--- Prometheus ---${RESET}"
PROM_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 http://localhost:9090/-/healthy 2>/dev/null || echo "000")
if [ "$PROM_RESPONSE" = "200" ]; then
    check_pass "Prometheus" "ヘルスチェック OK (HTTP ${PROM_RESPONSE}, :9090)"
else
    check_fail "Prometheus" "ヘルスチェック失敗 (HTTP ${PROM_RESPONSE}, :9090)"
fi
echo ""

# 4. Loki ヘルスチェック
echo -e "${BOLD}--- Loki ---${RESET}"
LOKI_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 http://localhost:3100/ready 2>/dev/null || echo "000")
if [ "$LOKI_RESPONSE" = "200" ]; then
    check_pass "Loki" "ヘルスチェック OK (HTTP ${LOKI_RESPONSE}, :3100)"
else
    check_fail "Loki" "ヘルスチェック失敗 (HTTP ${LOKI_RESPONSE}, :3100)"
fi
echo ""

# 5. Grafana ヘルスチェック
echo -e "${BOLD}--- Grafana ---${RESET}"
GRAFANA_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 http://localhost:3000/api/health 2>/dev/null || echo "000")
if [ "$GRAFANA_RESPONSE" = "200" ]; then
    check_pass "Grafana" "ヘルスチェック OK (HTTP ${GRAFANA_RESPONSE}, :3000)"
else
    check_fail "Grafana" "ヘルスチェック失敗 (HTTP ${GRAFANA_RESPONSE}, :3000)"
fi
echo ""

# 6. Grafana ダッシュボード存在確認
echo -e "${BOLD}--- Grafana ダッシュボード ---${RESET}"
DASHBOARD_RESPONSE=$(curl -s --connect-timeout 5 http://localhost:3000/api/dashboards/uid/claude-code-overview 2>/dev/null || echo "")
if echo "$DASHBOARD_RESPONSE" | grep -q '"claude-code-overview"'; then
    DASHBOARD_TITLE=$(echo "$DASHBOARD_RESPONSE" | grep -o '"title":"[^"]*"' | head -1 || echo "")
    check_pass "ダッシュボード" "claude-code-overview が存在 (${DASHBOARD_TITLE})"
else
    check_fail "ダッシュボード" "claude-code-overview が見つからない（Grafana 未起動またはプロビジョニング失敗）"
fi
echo ""

# --- サマリー ---
echo -e "${BOLD}=== サマリー ===${RESET}"
TOTAL=$((PASS_COUNT + FAIL_COUNT))
echo -e "  合計: ${TOTAL} チェック"
echo -e "  ${GREEN}PASS: ${PASS_COUNT}${RESET}"
echo -e "  ${RED}FAIL: ${FAIL_COUNT}${RESET}"
echo ""

if [ "$FAIL_COUNT" -eq 0 ]; then
    echo -e "${GREEN}${BOLD}全チェック合格${RESET}"
    exit 0
else
    echo -e "${RED}${BOLD}${FAIL_COUNT} 件のチェックが失敗${RESET}"
    echo ""
    echo "トラブルシューティング:"
    echo "  1. docker compose up -d でサービスを起動してください"
    echo "  2. docker compose logs <サービス名> でログを確認してください"
    echo "  3. サービスの起動完了まで数秒待ってから再実行してください"
    exit 1
fi
