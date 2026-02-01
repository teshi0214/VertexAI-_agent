# Agent Engine デプロイ手順

## ファイル構成

```
deploy/
├── 01_create_service_account.sh   # サービスアカウント作成
├── 02_deploy_agent.sh             # Agent Engineにデプロイ
├── 03_test_agent.sh               # デプロイしたAgentをテスト
├── 04_delete_agent.sh             # Agent削除（クリーンアップ）
├── deploy_to_agent_engine.py      # デプロイ用Pythonスクリプト
├── test_agent.py                  # テスト用Pythonスクリプト
└── README.md                      # このファイル
```

## 実行手順

### 1. サービスアカウント作成

```bash
cd /Users/teshigawaraosamutaira/Desktop/BQ_remote_Ver2/GCS_agent
./deploy/01_create_service_account.sh
```

**作成されるサービスアカウント:**
- `adk-search-agent@geminni-dev.iam.gserviceaccount.com`

**付与される権限:**
- `roles/discoveryengine.viewer` - Vertex AI Search検索
- `roles/aiplatform.user` - Vertex AI利用
- `roles/storage.objectViewer` - GCSアクセス

### 2. Agent Engineにデプロイ

```bash
./deploy/02_deploy_agent.sh
```

**出力:**
- `deploy/endpoint_info.txt` にエンドポイント情報が保存されます

### 3. テスト

```bash
./deploy/03_test_agent.sh
```

### 4. 削除（不要になったら）

```bash
./deploy/04_delete_agent.sh
```

## Open WebUI から呼び出す

デプロイ後、`endpoint_info.txt` に記載された `AGENT_RESOURCE_NAME` を使用：

```python
import vertexai
from vertexai import agent_engines

vertexai.init(project="geminni-dev", location="us-central1")

# Agent Engine に接続
agent = agent_engines.get("projects/geminni-dev/locations/us-central1/reasoningEngines/XXXXXX")

# セッション作成
session = agent.create_session()

# メッセージ送信
response = session.send_message("リモコンのボタンと主な機能を教えて")
print(response.text)
```

## トラブルシューティング

### 権限エラー

```bash
# サービスアカウントの権限確認
gcloud projects get-iam-policy geminni-dev \
  --filter="bindings.members:adk-search-agent@geminni-dev.iam.gserviceaccount.com" \
  --format="table(bindings.role)"
```

### デプロイ失敗

```bash
# Vertex AI API 有効化確認
gcloud services list --enabled --filter="name:aiplatform.googleapis.com"

# 有効化されていない場合
gcloud services enable aiplatform.googleapis.com
```
