#!/bin/bash
# ==============================================
# 2. Agent Engine にデプロイ
# ==============================================

set -e

# 設定
PROJECT_ID="geminni-dev"
REGION="us-central1"
SA_EMAIL="adk-search-agent@${PROJECT_ID}.iam.gserviceaccount.com"
AGENT_NAME="customer-support-agent"

echo "=========================================="
echo "Agent Engine デプロイ"
echo "=========================================="
echo "Project: ${PROJECT_ID}"
echo "Region: ${REGION}"
echo "Service Account: ${SA_EMAIL}"
echo "Agent Name: ${AGENT_NAME}"
echo ""

# デプロイスクリプト実行
cd "$(dirname "$0")/.."

python3 deploy/deploy_to_agent_engine.py \
    --project_id=${PROJECT_ID} \
    --region=${REGION} \
    --service_account=${SA_EMAIL} \
    --agent_name=${AGENT_NAME}

echo ""
echo "デプロイ完了！"
