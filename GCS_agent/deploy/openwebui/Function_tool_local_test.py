"""
ローカル環境でAgent Engineをテストするスクリプト
vertexai SDK を使用
"""

import vertexai
from vertexai import agent_engines

# 設定
PROJECT_ID = "geminni-dev"
REGION = "us-central1"
AGENT_RESOURCE_NAME = "projects/394998728779/locations/us-central1/reasoningEngines/5172943823453552640"

def test_agent(message: str) -> str:
    """Agent Engineにメッセージを送信してテスト"""
    
    # 初期化
    vertexai.init(project=PROJECT_ID, location=REGION)
    
    # エージェント取得
    print(f"Connecting to: {AGENT_RESOURCE_NAME}")
    agent = agent_engines.get(AGENT_RESOURCE_NAME)
    
    # セッション作成
    print("Creating session...")
    session = agent.create_session()
    
    # メッセージ送信
    print(f"Sending message: {message}")
    response = session.send_message(message)
    
    # 結果を返す
    if hasattr(response, 'text'):
        return response.text
    elif isinstance(response, dict):
        return response.get('output', str(response))
    else:
        return str(response)


if __name__ == "__main__":
    # テスト
    test_message = "リモコンのボタンと主な機能を教えて"
    
    print("=" * 50)
    print("Agent Engine テスト")
    print("=" * 50)
    
    try:
        result = test_agent(test_message)
        print(f"\n結果:\n{result}")
    except Exception as e:
        print(f"\nエラー: {e}")
