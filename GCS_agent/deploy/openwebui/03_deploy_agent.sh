#!/bin/bash
# ==============================================
# 3. Agent EngineをデプロイしてOpen WebUIと連携
# ==============================================

set -e

# 設定
PROJECT_ID="geminni-dev"
REGION="us-central1"
SA_EMAIL="adk-search-agent@${PROJECT_ID}.iam.gserviceaccount.com"
STAGING_BUCKET="gs://${PROJECT_ID}-agent-staging"

echo "=========================================="
echo "Agent Engine デプロイ"
echo "=========================================="

cd "$(dirname "$0")/../.."

python3 << 'EOF'
import vertexai
from vertexai import agent_engines
from google.adk.agents import LlmAgent
from google.adk.tools import FunctionTool
from google.cloud import discoveryengine_v1 as discoveryengine
from typing import Any

PROJECT_ID = "geminni-dev"
REGION = "us-central1"
SA_EMAIL = "adk-search-agent@geminni-dev.iam.gserviceaccount.com"
APP_ID = "gemini-enterprise-17698417_1769841720533"

print("Initializing Vertex AI...")
vertexai.init(
    project=PROJECT_ID, 
    location=REGION,
    staging_bucket=f"gs://{PROJECT_ID}-agent-staging",
)

print("Creating agent...")

async def search(query: str) -> dict[str, Any]:
    """Enterprise機能でデータストアを検索"""
    client = discoveryengine.SearchServiceClient()
    
    response = client.search(
        discoveryengine.SearchRequest(
            serving_config=f"projects/{PROJECT_ID}/locations/global/collections/default_collection/engines/{APP_ID}/servingConfigs/default_search",
            query=query,
            page_size=10,
            content_search_spec=discoveryengine.SearchRequest.ContentSearchSpec(
                extractive_content_spec=discoveryengine.SearchRequest.ContentSearchSpec.ExtractiveContentSpec(
                    max_extractive_answer_count=5,
                    max_extractive_segment_count=5,
                ),
                summary_spec=discoveryengine.SearchRequest.ContentSearchSpec.SummarySpec(
                    summary_result_count=5,
                    include_citations=True,
                ),
            ),
        )
    )
    
    answers, segments = [], []
    for result in response.results:
        if result.document.derived_struct_data:
            derived = dict(result.document.derived_struct_data)
            for ans in derived.get("extractive_answers", []):
                d = dict(ans) if hasattr(ans, 'keys') else {}
                answers.append(d.get('content') or d.get('text') or str(ans))
            for seg in derived.get("extractive_segments", []):
                d = dict(seg) if hasattr(seg, 'keys') else {}
                segments.append(d.get('content') or d.get('text') or str(seg))
    
    summary = response.summary.summary_text if hasattr(response, 'summary') and response.summary else None
    
    return {"summary": summary, "answers": answers, "segments": segments}

agent = LlmAgent(
    name="enterprise_search_agent",
    model="gemini-2.0-flash",
    tools=[FunctionTool(func=search)],
    instruction="""あなたはVertex AI Searchを使用してドキュメントを検索するエージェントです。

【重要】ユーザーからの質問には、必ず最初にsearchツールを使用してデータストアを検索してください。
自分の知識で回答せず、必ず検索結果に基づいて回答してください。

検索結果の活用（優先度順）：
1. summary: AI生成サマリー
2. answers: 質問への直接回答
3. segments: 関連テキスト

取得した情報はすべて詳細に回答に含めてください。日本語で回答。""",
)

print("Deploying to Agent Engine...")
remote_agent = agent_engines.create(
    agent_engine=agent,
    requirements=[
        "google-cloud-aiplatform[agent_engines,adk]",
        "google-cloud-discoveryengine>=0.13.0",
        "google-adk",
    ],
    display_name="customer-support-agent",
    description="カスタマーサポート用Vertex AI Search Enterpriseエージェント",
    service_account=SA_EMAIL,
)

print(f"\n==========================================")
print(f"デプロイ成功！")
print(f"==========================================")
print(f"Resource Name: {remote_agent.resource_name}")

# 保存
with open("deploy/openwebui/agent_info.txt", "w") as f:
    f.write(f"AGENT_RESOURCE_NAME={remote_agent.resource_name}\n")

print(f"\nAgent情報を deploy/openwebui/agent_info.txt に保存しました")
EOF
