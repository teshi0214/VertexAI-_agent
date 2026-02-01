#!/bin/bash
# ==============================================
# 1. サービスアカウント作成 & 権限付与
# ==============================================

set -e  # エラーで停止

# 設定
PROJECT_ID="geminni-dev"
SA_NAME="adk-search-agent"
SA_EMAIL="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
REGION="us-central1"

echo "=========================================="
echo "1. サービスアカウント作成"
echo "=========================================="

# 既存チェック
if gcloud iam service-accounts describe ${SA_EMAIL} --project=${PROJECT_ID} > /dev/null 2>&1; then
    echo "サービスアカウント ${SA_EMAIL} は既に存在します"
else
    gcloud iam service-accounts create ${SA_NAME} \
        --display-name="ADK Search Agent for Customer Support" \
        --description="Agent Engine用サービスアカウント" \
        --project=${PROJECT_ID}
    echo "サービスアカウント作成完了: ${SA_EMAIL}"
fi

echo ""
echo "=========================================="
echo "2. 権限付与"
echo "=========================================="

# Vertex AI Search 検索権限
echo "付与: roles/discoveryengine.viewer"
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
    --member="serviceAccount:${SA_EMAIL}" \
    --role="roles/discoveryengine.viewer" \
    --condition=None \
    --quiet

# Vertex AI 利用権限（Agent Engine用）
echo "付与: roles/aiplatform.user"
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
    --member="serviceAccount:${SA_EMAIL}" \
    --role="roles/aiplatform.user" \
    --condition=None \
    --quiet

# Storage読み取り権限（GCSアクセス用、必要に応じて）
echo "付与: roles/storage.objectViewer"
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
    --member="serviceAccount:${SA_EMAIL}" \
    --role="roles/storage.objectViewer" \
    --condition=None \
    --quiet

echo ""
echo "=========================================="
echo "完了"
echo "=========================================="
echo "サービスアカウント: ${SA_EMAIL}"
echo ""
echo "次のステップ: ./02_deploy_agent.sh を実行"
