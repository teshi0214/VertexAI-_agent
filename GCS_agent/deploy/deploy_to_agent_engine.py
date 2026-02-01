"""
Agent Engine デプロイスクリプト
"""

import argparse
import vertexai
from vertexai import agent_engines
from google.adk.agents import LlmAgent
from google.adk.tools import FunctionTool
from google.cloud import discoveryengine_v1 as discoveryengine
from typing import Any


def create_agent(project_id: str, app_id: str):
    """エージェントを作成"""
    
    async def search(query: str) -> dict[str, Any]:
        """Enterprise機能でデータストアを検索"""
        client = discoveryengine.SearchServiceClient()
        
        response = client.search(
            discoveryengine.SearchRequest(
                serving_config=f"projects/{project_id}/locations/global/collections/default_collection/engines/{app_id}/servingConfigs/default_search",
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
    
    return agent


def main():
    parser = argparse.ArgumentParser(description='Deploy ADK Agent to Agent Engine')
    parser.add_argument('--project_id', required=True, help='GCP Project ID')
    parser.add_argument('--region', default='us-central1', help='Region')
    parser.add_argument('--service_account', required=True, help='Service Account Email')
    parser.add_argument('--agent_name', default='customer-support-agent', help='Agent Name')
    args = parser.parse_args()
    
    # Vertex AI 初期化（staging_bucket必須）
    staging_bucket = f"gs://{args.project_id}-agent-staging"
    vertexai.init(
        project=args.project_id, 
        location=args.region,
        staging_bucket=staging_bucket,
    )
    print(f"  Staging Bucket: {staging_bucket}")
    
    # App ID（ハードコード - 必要に応じて引数化）
    APP_ID = "gemini-enterprise-17698417_1769841720533"
    
    print(f"Creating agent...")
    agent = create_agent(args.project_id, APP_ID)
    
    print(f"Deploying to Agent Engine...")
    print(f"  Project: {args.project_id}")
    print(f"  Region: {args.region}")
    print(f"  Service Account: {args.service_account}")
    
    # Agent Engine にデプロイ（新しいAPI）
    remote_agent = agent_engines.create(
        agent_engine=agent,
        requirements=[
            "google-cloud-aiplatform[agent_engines,adk]",
            "google-cloud-discoveryengine>=0.13.0",
            "google-adk",
        ],
        display_name=args.agent_name,
        description="カスタマーサポート用Vertex AI Search Enterpriseエージェント",
        service_account=args.service_account,
    )
    
    print(f"\n========================================")
    print(f"デプロイ成功！")
    print(f"========================================")
    print(f"Resource Name: {remote_agent.resource_name}")
    print(f"\nOpen WebUIから呼び出す際のエンドポイント:")
    print(f"  {remote_agent.resource_name}")
    
    # エンドポイント情報をファイルに保存
    with open("deploy/endpoint_info.txt", "w") as f:
        f.write(f"AGENT_RESOURCE_NAME={remote_agent.resource_name}\n")
        f.write(f"PROJECT_ID={args.project_id}\n")
        f.write(f"REGION={args.region}\n")
    
    print(f"\nエンドポイント情報を deploy/endpoint_info.txt に保存しました")


if __name__ == "__main__":
    main()
