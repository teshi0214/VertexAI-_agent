#!/bin/bash
# ==============================================
# 環境変数設定テンプレート
# ==============================================
# このファイルをコピーして config.sh として保存し、
# 値を自分の環境に合わせて修正してください。
#
# 使い方:
#   cp config.template.sh config.sh
#   vim config.sh  # 値を編集
#   source config.sh
# ==============================================

# GCPプロジェクト設定
export PROJECT_ID="your-project-id"
export PROJECT_NUMBER="123456789012"
export REGION="us-central1"

# Vertex AI Search 設定
export VERTEX_SEARCH_APP_ID="your-app-id_xxxxxxxxxx"

# サービスアカウント設定
export SA_NAME="adk-search-agent"
export SA_EMAIL="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"

# GCS設定
export STAGING_BUCKET="gs://${PROJECT_ID}-agent-staging"

# Cloud Run設定
export CLOUDRUN_SERVICE_NAME="open-webui"
export ARTIFACT_REPO_NAME="open-webui"

echo "環境変数を設定しました: PROJECT_ID=${PROJECT_ID}"
