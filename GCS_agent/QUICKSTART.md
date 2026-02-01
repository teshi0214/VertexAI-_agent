# 🚀 クイックスタートガイド

## 5分でデプロイ

### 1. 設定ファイル作成

```bash
cd /path/to/GCS_agent
cp config.template.sh config.sh
```

`config.sh` を編集:
```bash
export PROJECT_ID="your-project-id"        # 必須
export PROJECT_NUMBER="123456789012"       # 必須
export VERTEX_SEARCH_APP_ID="your-app-id"  # 必須
```

### 2. 一括デプロイ

```bash
# 設定読み込み
source config.sh

# 権限付与
chmod +x deploy/*.sh deploy/openwebui/*.sh

# 実行（順番に）
./deploy/openwebui/01_setup_gcp.sh      # GCP環境準備
./deploy/01_create_service_account.sh    # サービスアカウント作成
./deploy/02_deploy_agent.sh              # Agent Engineデプロイ
./deploy/openwebui/02_deploy_openwebui.sh # Open WebUIデプロイ
```

### 3. Function登録

1. Open WebUI URL にアクセス
2. Workspace → Functions → 新規作成
3. `deploy/openwebui/Function_tool.py` を貼り付け
4. ENGINE_ID を Step 2 の出力値に変更
5. 保存

### 完了！ 🎉

---

## 必要な情報の確認方法

### PROJECT_NUMBER

```bash
gcloud projects describe YOUR_PROJECT_ID --format='value(projectNumber)'
```

### VERTEX_SEARCH_APP_ID

1. Console → Vertex AI Search → アプリ選択
2. URLから取得: `.../engines/{APP_ID}/...`

### AGENT_ENGINE_ID

`./deploy/02_deploy_agent.sh` 実行後の出力:
```
Resource Name: projects/xxx/locations/xxx/reasoningEngines/{ENGINE_ID}
```
