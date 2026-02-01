#!/bin/bash
# ==============================================
# 3. デプロイしたAgentをテスト
# ==============================================

set -e

# 設定読み込み
if [ ! -f "deploy/endpoint_info.txt" ]; then
    echo "エラー: endpoint_info.txt が見つかりません"
    echo "先に 02_deploy_agent.sh を実行してください"
    exit 1
fi

source deploy/endpoint_info.txt

echo "=========================================="
echo "Agent Engine テスト"
echo "=========================================="
echo "Resource Name: ${AGENT_RESOURCE_NAME}"
echo ""

# テストスクリプト実行
python3 deploy/test_agent.py \
    --resource_name="${AGENT_RESOURCE_NAME}" \
    --project_id="${PROJECT_ID}" \
    --region="${REGION}"
