# Vertex AI Search Enterprise + Agent Engine 構築ガイド

## 📋 概要

このプロジェクトは、GCS上のドキュメント（PDF、Excel等）をVertex AI Search Enterpriseで検索し、Open WebUIから利用できるカスタマーサポートbotを構築するものです。

```
┌─────────────────────────────────────────────────────────────────────┐
│                      システム構成図                                  │
│                                                                     │
│  ユーザー                                                            │
│      │                                                              │
│      ▼                                                              │
│  ┌─────────────────────────────────────────┐                       │
│  │         Cloud Run (Open WebUI)          │                       │
│  │         - チャットUI                     │                       │
│  │         - Function/Pipe で連携          │                       │
│  └────────────────────┬────────────────────┘                       │
│                       │ REST API                                    │
│                       ▼                                             │
│  ┌─────────────────────────────────────────┐                       │
│  │         Agent Engine (ADK Agent)        │                       │
│  │         - サービスアカウント認証          │                       │
│  │         - セッション管理                 │                       │
│  └────────────────────┬────────────────────┘                       │
│                       │                                             │
│                       ▼                                             │
│  ┌─────────────────────────────────────────┐                       │
│  │    Vertex AI Search Enterprise          │                       │
│  │    - Extractive Answers                 │                       │
│  │    - Extractive Segments                │                       │
│  │    - AI Summary                         │                       │
│  └────────────────────┬────────────────────┘                       │
│                       │                                             │
│                       ▼                                             │
│  ┌─────────────────────────────────────────┐                       │
│  │         GCS (データソース)               │                       │
│  │         - PDF, Excel, etc.              │                       │
│  └─────────────────────────────────────────┘                       │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 📁 ディレクトリ構成

```
GCS_agent/
├── README.md                    # このファイル
├── agent_enterprise.py          # Agent Engine用エージェント（Enterprise版）
├── agent04.py                   # Standard版エージェント（参考）
│
├── deploy/
│   ├── 01_create_service_account.sh  # サービスアカウント作成
│   ├── 02_deploy_agent.sh            # Agent Engineデプロイ
│   ├── 03_test_agent.sh              # デプロイ後テスト
│   ├── 04_delete_agent.sh            # Agent Engine削除
│   ├── deploy_to_agent_engine.py     # デプロイスクリプト本体
│   │
│   └── openwebui/
│       ├── 01_setup_gcp.sh           # GCP環境セットアップ
│       ├── 02_deploy_openwebui.sh    # Open WebUI Cloud Runデプロイ
│       ├── 03_deploy_agent.sh        # Agent Engineデプロイ（統合版）
│       ├── Function_tool.py          # Open WebUI Function（本番用）
│       ├── Function_tool_local_test.py # ローカルテスト用
│       └── README.md                 # Open WebUIデプロイガイド
│
└── debug_multi_snippet.py       # デバッグ用スクリプト
```

---

## 🚀 デプロイ手順

### 前提条件

- Google Cloud SDK (`gcloud`) インストール済み
- Python 3.11+
- 必要なPythonパッケージ:
  ```bash
  pip install google-cloud-aiplatform google-cloud-discoveryengine google-adk
  ```

---

### Step 1: GCP環境セットアップ

```bash
cd /path/to/GCS_agent

# 実行権限付与
chmod +x deploy/*.sh
chmod +x deploy/openwebui/*.sh

# GCP環境セットアップ（API有効化、Artifact Registry、GCSバケット作成）
./deploy/openwebui/01_setup_gcp.sh
```

**作成されるリソース:**
- Artifact Registry: `us-central1-docker.pkg.dev/{PROJECT_ID}/open-webui`
- GCS Bucket: `gs://{PROJECT_ID}-agent-staging`
- 有効化されるAPI: Cloud Run, Cloud Build, Vertex AI, Discovery Engine等

---

### Step 2: サービスアカウント作成

```bash
./deploy/01_create_service_account.sh
```

**作成されるサービスアカウント:**
- `adk-search-agent@{PROJECT_ID}.iam.gserviceaccount.com`

**付与される権限:**
- `roles/discoveryengine.viewer` - Vertex AI Search アクセス
- `roles/aiplatform.user` - Vertex AI / Agent Engine アクセス
- `roles/storage.objectViewer` - GCS 読み取り

---

### Step 3: Agent Engine デプロイ

```bash
./deploy/02_deploy_agent.sh
```

**出力例:**
```
デプロイ成功！
Resource Name: projects/394998728779/locations/us-central1/reasoningEngines/5172943823453552640
```

> ⚠️ Resource Name は Open WebUI の Function 設定で使用します

---

### Step 4: Open WebUI デプロイ（Cloud Run）

```bash
./deploy/openwebui/02_deploy_openwebui.sh
```

**処理内容:**
1. ghcr.io から Open WebUI イメージを取得
2. Artifact Registry にコピー
3. Cloud Run にデプロイ

**出力例:**
```
Open WebUI URL: https://open-webui-xxxxx-uc.a.run.app
```

---

### Step 5: Open WebUI に Function 登録

1. Open WebUI にアクセス
2. 管理画面 → Workspace → Functions
3. 新規作成
4. `deploy/openwebui/Function_tool.py` の内容を貼り付け
5. 設定値を確認・修正:
   ```python
   PROJECT_ID = "394998728779"      # あなたのプロジェクト番号
   LOCATION = "us-central1"
   ENGINE_ID = "5172943823453552640" # Step 3 で取得した ID
   ```
6. 保存して有効化

---

## 🔧 他環境で使用する場合の修正箇所

### 必須修正箇所一覧

| ファイル | 変数名 | 説明 |
|---------|--------|------|
| `deploy/*.sh` | `PROJECT_ID` | GCPプロジェクトID |
| `deploy/*.sh` | `REGION` | リージョン（デフォルト: us-central1） |
| `agent_enterprise.py` | `PROJECT_ID` | GCPプロジェクトID |
| `agent_enterprise.py` | `APP_ID` | Vertex AI Search アプリID |
| `Function_tool.py` | `PROJECT_ID` | GCPプロジェクト番号 |
| `Function_tool.py` | `ENGINE_ID` | Agent Engine ID |

---

### 詳細: 各ファイルの修正箇所

#### 1. deploy/01_create_service_account.sh

```bash
# 修正箇所
PROJECT_ID="your-project-id"        # ← 変更
REGION="us-central1"                # ← 必要に応じて変更
SA_NAME="adk-search-agent"          # ← 必要に応じて変更
```

#### 2. deploy/02_deploy_agent.sh

```bash
# 修正箇所
PROJECT_ID="your-project-id"        # ← 変更
REGION="us-central1"                # ← 必要に応じて変更
```

#### 3. agent_enterprise.py

```python
# 修正箇所（ファイル上部）
PROJECT_ID = "your-project-id"      # ← 変更

# Vertex AI Search アプリID（コンソールで確認）
APP_ID = "your-app-id_xxxxxxxxxx"   # ← 変更
```

**APP_ID の確認方法:**
1. Google Cloud Console → Vertex AI Search
2. アプリを選択
3. URL から取得: `https://console.cloud.google.com/gen-app-builder/engines/{APP_ID}/...`

#### 4. deploy/openwebui/Function_tool.py

```python
class Valves(BaseModel):
    PROJECT_ID: str = Field(
        default="your-project-number",  # ← プロジェクト番号に変更
        ...
    )
    LOCATION: str = Field(
        default="us-central1",          # ← 必要に応じて変更
        ...
    )
    ENGINE_ID: str = Field(
        default="your-engine-id",       # ← Agent Engine ID に変更
        ...
    )
```

**PROJECT_ID（番号）の確認方法:**
```bash
gcloud projects describe your-project-id --format='value(projectNumber)'
```

---

## 📊 Vertex AI Search の設定

### データストア作成

1. Google Cloud Console → Vertex AI Search
2. 「アプリを作成」→ 検索アプリ
3. **Enterprise Edition** を選択（重要！）
4. データストアを作成:
   - ソース: Cloud Storage
   - パス: `gs://your-bucket/your-folder/`
   - ファイル形式: PDF, Excel等

### Enterprise Edition の機能

| 機能 | Standard | Enterprise |
|------|----------|------------|
| 基本検索 | ✅ | ✅ |
| Extractive Answers | ❌ | ✅ |
| Extractive Segments | ❌ | ✅ |
| AI Summary | ❌ | ✅ |

---

## 🔐 セキュリティ強化（オプション）

### IAP（Identity-Aware Proxy）の追加

```bash
# Load Balancer + IAP の設定
# → 特定のGoogleアカウントのみアクセス可能に
```

### Cloud Armor の追加

```bash
# WAF + DDoS保護
# → IP制限、レート制限等
```

---

## 🧪 テスト方法

### ローカルテスト（Agent Engine）

```bash
cd deploy/openwebui
python Function_tool_local_test.py
```

### デプロイ後テスト

```bash
./deploy/03_test_agent.sh
```

---

## 🗑️ リソース削除

### Agent Engine 削除

```bash
./deploy/04_delete_agent.sh
```

### Cloud Run 削除

```bash
gcloud run services delete open-webui --region=us-central1
```

### 全リソース削除

```bash
# サービスアカウント削除
gcloud iam service-accounts delete adk-search-agent@{PROJECT_ID}.iam.gserviceaccount.com

# GCSバケット削除
gsutil rm -r gs://{PROJECT_ID}-agent-staging

# Artifact Registry 削除
gcloud artifacts repositories delete open-webui --location=us-central1
```

---

## 💰 料金目安

| サービス | 料金 |
|---------|------|
| Cloud Run | 無料枠あり、その後は使用量課金 |
| Agent Engine | vCPU/メモリ時間課金 |
| Vertex AI Search Enterprise | $2.50 / 1,000クエリ |
| GCS | $0.02 / GB / 月 |

---

## 🐛 トラブルシューティング

### エラー: "staging_bucket が必要"

```bash
# GCS バケットを作成
gsutil mb -l us-central1 gs://{PROJECT_ID}-agent-staging
```

### エラー: "権限がありません"

```bash
# サービスアカウントに権限を追加
gcloud projects add-iam-policy-binding {PROJECT_ID} \
  --member="serviceAccount:adk-search-agent@{PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/aiplatform.user"
```

### エラー: "Agent Engine メソッドが見つかりません"

REST API のエンドポイントを確認:
- ❌ `:query`
- ✅ `:streamQuery`

Function_tool.py の URL を確認してください。

### Cloud Run ログの確認

```bash
gcloud run services logs read open-webui --region=us-central1 --limit=50
```

---

## 📚 参考リンク

- [Vertex AI Search ドキュメント](https://cloud.google.com/generative-ai-app-builder/docs)
- [Agent Engine ドキュメント](https://cloud.google.com/vertex-ai/generative-ai/docs/agent-engine)
- [ADK ドキュメント](https://google.github.io/adk-docs/)
- [Open WebUI](https://github.com/open-webui/open-webui)

---

## 📝 更新履歴

| 日付 | 内容 |
|------|------|
| 2025-02-01 | 初版作成 |
