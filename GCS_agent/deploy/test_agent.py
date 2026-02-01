"""
デプロイしたAgentのテストスクリプト
"""

import argparse
import vertexai
from vertexai import agent_engines


def main():
    parser = argparse.ArgumentParser(description='Test deployed Agent')
    parser.add_argument('--resource_name', required=True, help='Agent Resource Name')
    parser.add_argument('--project_id', required=True, help='GCP Project ID')
    parser.add_argument('--region', default='us-central1', help='Region')
    args = parser.parse_args()
    
    # Vertex AI 初期化
    vertexai.init(project=args.project_id, location=args.region)
    
    print(f"Connecting to Agent: {args.resource_name}")
    
    # Agent Engine に接続
    agent = agent_engines.get(args.resource_name)
    
    # セッション作成
    session = agent.create_session()
    print(f"Session created: {session.session_id}")
    
    # テストクエリ
    test_queries = [
        "リモコンのボタンと主な機能を教えて",
        "画面サイズの切り替え方法は？",
    ]
    
    for query in test_queries:
        print(f"\n{'='*50}")
        print(f"質問: {query}")
        print('='*50)
        
        response = session.send_message(query)
        print(f"回答:\n{response.text}")
    
    print(f"\n\nテスト完了！")


if __name__ == "__main__":
    main()
