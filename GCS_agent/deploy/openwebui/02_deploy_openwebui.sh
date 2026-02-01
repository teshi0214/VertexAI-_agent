#!/bin/bash
# ==============================================
# 2. Open WebUI をCloud Runにデプロイ
#    （Cloud Build使用 - ローカルDocker不要）
# ==============================================

set -e

# 設定
PROJECT_ID="geminni-dev"
REGION="us-central1"
SERVICE_NAME="open-webui"
REPO_NAME="open-webui"
IMAGE_URI="${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPO_NAME}/open-webui:latest"

# サービスアカウント
SA_EMAIL="adk-search-agent@${PROJECT_ID}.iam.gserviceaccount.com"

# スクリプトのディレクトリ
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "=========================================="
echo "Open WebUI デプロイ（Cloud Build使用）"
echo "=========================================="
echo "Project: ${PROJECT_ID}"
echo "Region: ${REGION}"
echo "Service: ${SERVICE_NAME}"
echo "Image: ${IMAGE_URI}"
echo "Service Account: ${SA_EMAIL}"
echo ""

echo "1. Cloud Build設定ファイル作成..."
cat > ${SCRIPT_DIR}/cloudbuild.yaml <<EOF
steps:
  - name: 'gcr.io/cloud-builders/docker'
    args: ['pull', 'ghcr.io/open-webui/open-webui:main']
  - name: 'gcr.io/cloud-builders/docker'
    args: ['tag', 'ghcr.io/open-webui/open-webui:main', '${IMAGE_URI}']
  - name: 'gcr.io/cloud-builders/docker'
    args: ['push', '${IMAGE_URI}']
images:
  - '${IMAGE_URI}'
options:
  logging: CLOUD_LOGGING_ONLY
EOF

echo "2. Cloud Buildでイメージをコピー..."
echo "   (ghcr.io → Artifact Registry)"
gcloud builds submit --no-source --config=${SCRIPT_DIR}/cloudbuild.yaml --project=${PROJECT_ID}

# 一時ファイル削除
rm -f ${SCRIPT_DIR}/cloudbuild.yaml

echo ""
echo "3. Cloud Runにデプロイ..."
gcloud run deploy ${SERVICE_NAME} \
    --image=${IMAGE_URI} \
    --region=${REGION} \
    --platform=managed \
    --allow-unauthenticated \
    --service-account=${SA_EMAIL} \
    --memory=2Gi \
    --cpu=2 \
    --min-instances=0 \
    --max-instances=3 \
    --port=8080 \
    --set-env-vars="WEBUI_AUTH=false" \
    --set-env-vars="ENABLE_SIGNUP=true" \
    --set-env-vars="DEFAULT_MODELS=gemini-2.0-flash" \
    --set-env-vars="GOOGLE_CLOUD_PROJECT=${PROJECT_ID}" \
    --set-env-vars="GOOGLE_CLOUD_REGION=${REGION}" \
    --timeout=300

echo ""
echo "4. サービスURL取得..."
SERVICE_URL=$(gcloud run services describe ${SERVICE_NAME} --region=${REGION} --format='value(status.url)')

echo ""
echo "=========================================="
echo "デプロイ完了！"
echo "=========================================="
echo ""
echo "Open WebUI URL: ${SERVICE_URL}"
echo ""
echo "このURLにアクセスしてOpen WebUIを使用できます"

# URL情報を保存
mkdir -p ${SCRIPT_DIR}
echo "OPENWEBUI_URL=${SERVICE_URL}" > ${SCRIPT_DIR}/service_info.txt
echo "PROJECT_ID=${PROJECT_ID}" >> ${SCRIPT_DIR}/service_info.txt
echo "REGION=${REGION}" >> ${SCRIPT_DIR}/service_info.txt
