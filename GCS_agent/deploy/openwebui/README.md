# Open WebUI + Agent Engine デプロイガイド

## 構成図

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────────┐
│   ユーザー       │────▶│  Cloud Run      │────▶│  Agent Engine       │
│                 │     │  (Open WebUI)   │     │  (ADK Agent)        │
└─────────────────┘     └─────────────────┘     └──────────┬──────────┘
                                                           │
                                                           ▼
                                               ┌─────────────────────┐
                                               │ Vertex AI Search    │
                                               │ Enterprise          │
                                               └─────────────────────┘
```

## ファイル構成

```
deploy/openwebui/
├── 01_setup_gcp.sh        # GCP環境セットアップ
├── 02_deploy_openwebui.sh # Open WebUIデプロイ
├── 03_deploy_agent.sh     # Agent Engineデプロイ
└── README.md              # このファイル
```

## 実行手順

### Step 1: GCP環境セットアップ

```bash
cd /Users/teshigawaraosamutaira/Desktop/BQ_remote_Ver2/GCS_agent
chmod +x deploy/openwebui/*.sh

./deploy/openwebui/01_setup_gcp.sh
```

**作成されるもの:**
- Artifact Registry リポジトリ: `open-webui`
- GCS Staging Bucket: `geminni-dev-agent-staging`
- 必要なAPI有効化

### Step 2: サービスアカウント作成（まだの場合）

```bash
./deploy/01_create_service_account.sh
```

### Step 3: Open WebUI デプロイ

```bash
./deploy/openwebui/02_deploy_openwebui.sh
```

**デプロイ後:**
- Cloud Run URL が表示されます
- `openwebui/service_info.txt` に情報保存

### Step 4: Agent Engine デプロイ

```bash
./deploy/openwebui/03_deploy_agent.sh
```

**デプロイ後:**
- Agent Resource Name が表示されます
- `openwebui/agent_info.txt` に情報保存

## Open WebUI と Agent Engine の連携

### 方法1: Open WebUI の Function として登録

Open WebUI の管理画面 → Functions → 新規作成

```python
import vertexai
from vertexai import agent_engines

async def call_agent(query: str) -> str:
    """Agent Engineを呼び出す"""
    vertexai.init(project="geminni-dev", location="us-central1")
    
    agent = agent_engines.get("AGENT_RESOURCE_NAME")  # agent_info.txt から取得
    session = agent.create_session()
    response = session.send_message(query)
    
    return response.text
```

### 方法2: Pipe として登録

Open WebUI では Pipe 機能でカスタムバックエンドを追加できます。

## トラブルシューティング

### Cloud Run デプロイエラー

```bash
# ログ確認
gcloud run services logs read open-webui --region=us-central1

# サービス状態確認
gcloud run services describe open-webui --region=us-central1
```

### Agent Engine デプロイエラー

```bash
# Staging Bucket 確認
gsutil ls gs://geminni-dev-agent-staging

# サービスアカウント権限確認
gcloud projects get-iam-policy geminni-dev \
  --filter="bindings.members:adk-search-agent@geminni-dev.iam.gserviceaccount.com"
```

### 権限エラー

```bash
# 追加権限付与
gcloud projects add-iam-policy-binding geminni-dev \
  --member="serviceAccount:adk-search-agent@geminni-dev.iam.gserviceaccount.com" \
  --role="roles/storage.admin"
```

## 料金目安

| サービス | 料金 |
|---------|------|
| Cloud Run | 無料枠あり、その後は使用量課金 |
| Agent Engine | vCPU/メモリ時間課金 |
| Vertex AI Search | $2.50 / 1,000クエリ |
| GCS | $0.02 / GB / 月 |

## 削除方法

```bash
# Open WebUI削除
gcloud run services delete open-webui --region=us-central1

# Agent Engine削除
# agent_info.txt の AGENT_RESOURCE_NAME を使用
python3 -c "
import vertexai
from vertexai import agent_engines
vertexai.init(project='geminni-dev', location='us-central1')
agent_engines.delete('AGENT_RESOURCE_NAME')
"

# Staging Bucket削除（オプション）
gsutil rm -r gs://geminni-dev-agent-staging
```
