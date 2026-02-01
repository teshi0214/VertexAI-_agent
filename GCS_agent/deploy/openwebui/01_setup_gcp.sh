#!/bin/bash
# ==============================================
# 1. GCP環境セットアップ（Artifact Registry, GCS等）
# ==============================================

set -e

# 設定
PROJECT_ID="geminni-dev"
REGION="us-central1"
REPO_NAME="open-webui"
STAGING_BUCKET="${PROJECT_ID}-agent-staging"

echo "=========================================="
echo "GCP環境セットアップ"
echo "=========================================="
echo "Project: ${PROJECT_ID}"
echo "Region: ${REGION}"
echo ""

# プロジェクト設定
gcloud config set project ${PROJECT_ID}

echo "1. 必要なAPIを有効化..."
gcloud services enable \
    artifactregistry.googleapis.com \
    run.googleapis.com \
    cloudbuild.googleapis.com \
    aiplatform.googleapis.com \
    discoveryengine.googleapis.com \
    storage.googleapis.com \
    --quiet

echo ""
echo "2. Artifact Registry リポジトリ作成..."
if gcloud artifacts repositories describe ${REPO_NAME} --location=${REGION} > /dev/null 2>&1; then
    echo "   リポジトリ ${REPO_NAME} は既に存在します"
else
    gcloud artifacts repositories create ${REPO_NAME} \
        --repository-format=docker \
        --location=${REGION} \
        --description="Open WebUI Docker images"
    echo "   リポジトリ作成完了: ${REPO_NAME}"
fi

echo ""
echo "3. Staging用GCSバケット作成..."
if gsutil ls gs://${STAGING_BUCKET} > /dev/null 2>&1; then
    echo "   バケット gs://${STAGING_BUCKET} は既に存在します"
else
    gsutil mb -l ${REGION} gs://${STAGING_BUCKET}
    echo "   バケット作成完了: gs://${STAGING_BUCKET}"
fi

echo ""
echo "4. Docker認証設定..."
gcloud auth configure-docker ${REGION}-docker.pkg.dev --quiet

echo ""
echo "=========================================="
echo "セットアップ完了！"
echo "=========================================="
echo ""
echo "Artifact Registry: ${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPO_NAME}"
echo "Staging Bucket: gs://${STAGING_BUCKET}"
echo ""
echo "次のステップ: ./02_deploy_openwebui.sh を実行"
