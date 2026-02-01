"""
title: Vertex AI Agent Engine - Customer Support
author: Teshi
version: 1.0.0
license: MIT
description: Vertex AI Search Enterprise を使用したカスタマーサポートエージェント
"""

from pydantic import BaseModel, Field
from typing import Iterator, Union, List, Dict
import requests
import json


class Pipe:
    class Valves(BaseModel):
        PROJECT_ID: str = Field(
            default="394998728779",
            description="Google Cloud プロジェクト番号",
        )
        LOCATION: str = Field(
            default="us-central1",
            description="ロケーション",
        )
        ENGINE_ID: str = Field(
            default="5172943823453552640",
            description="Agent Engine ID",
        )

    def __init__(self):
        self.valves = self.Valves()
        self.name = "Customer Support Agent"

    def pipes(self) -> List[Dict[str, str]]:
        """利用可能なエージェントのリストを返す"""
        return [
            {
                "id": "customer-support",
                "name": "AGENT/Customer Support (Vertex AI Search)"
            }
        ]

    def pipe(self, body: dict, __user__: dict = None) -> Union[str, Iterator[str]]:
        """エージェントでクエリを実行"""
        
        try:
            # Cloud Run環境ではWorkload Identityを使用
            from google.auth import default
            from google.auth.transport.requests import Request as GoogleRequest
            
            # デフォルト認証（Cloud Runのサービスアカウント）
            credentials, project = default(
                scopes=['https://www.googleapis.com/auth/cloud-platform']
            )
            credentials.refresh(GoogleRequest())
            
            # メッセージを取得
            messages = body.get("messages", [])
            user_message = ""
            
            for msg in reversed(messages):
                if msg.get("role") == "user":
                    user_message = msg.get("content", "")
                    break
            
            if not user_message:
                return "Error: ユーザーメッセージが見つかりません"
            
            # ユーザーIDを取得
            user_id = "default-user"
            if __user__:
                user_id = __user__.get("id", "default-user")
            
            # REST API エンドポイント
            url = (
                f"https://{self.valves.LOCATION}-aiplatform.googleapis.com/v1/"
                f"projects/{self.valves.PROJECT_ID}/locations/{self.valves.LOCATION}/"
                f"reasoningEngines/{self.valves.ENGINE_ID}:streamQuery"
            )
            
            headers = {
                "Authorization": f"Bearer {credentials.token}",
                "Content-Type": "application/json",
            }
            
            # ペイロード
            payload = {
                "input": {
                    "message": user_message,
                    "user_id": user_id
                }
            }
            
            # ストリーミングモード
            if body.get("stream", False):
                return self._stream_response(url, payload, headers)
            
            # 非ストリーミングモード
            else:
                response = requests.post(url=url, json=payload, headers=headers)
                response.raise_for_status()
                result = response.json()
                
                # テキストを抽出
                return self._extract_text(result)
                
        except Exception as e:
            import traceback
            error_details = traceback.format_exc()
            print(f"Error details: {error_details}")
            return f"Error: {str(e)}\n\nDetails:\n{error_details}"

    def _extract_text(self, result) -> str:
        """レスポンスからテキストを抽出"""
        if isinstance(result, dict):
            # content.parts[0].text 形式
            if 'content' in result and 'parts' in result['content']:
                parts = result['content']['parts']
                if len(parts) > 0 and 'text' in parts[0]:
                    return parts[0]['text']
            # text 形式
            elif 'text' in result:
                return result['text']
            # output 形式
            elif 'output' in result:
                output = result['output']
                if isinstance(output, str):
                    return output
                elif isinstance(output, dict):
                    return self._extract_text(output)
            # それ以外はJSON表示
            else:
                return json.dumps(result, indent=2, ensure_ascii=False)
        else:
            return str(result)

    def _stream_response(self, url: str, payload: dict, headers: dict) -> Iterator[str]:
        """ストリーミングレスポンスを処理"""
        def stream_generator():
            try:
                response = requests.post(
                    url=url,
                    json=payload,
                    headers=headers,
                    stream=True
                )
                response.raise_for_status()
                
                for line in response.iter_lines():
                    if line:
                        try:
                            event = json.loads(line.decode('utf-8'))
                            text = self._extract_text(event)
                            if text:
                                yield text
                        except json.JSONDecodeError:
                            pass
            except Exception as e:
                yield f"\n\nError: {str(e)}"
        
        return stream_generator()
