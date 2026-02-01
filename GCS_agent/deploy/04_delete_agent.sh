#!/bin/bash
# ==============================================
# 4. Agent削除（クリーンアップ用）
# ==============================================

set -e

# 設定読み込み
if [ ! -f "deploy/endpoint_info.txt" ]; then
    echo "エラー: endpoint_info.txt が見つかりません"
    exit 1
fi

source deploy/endpoint_info.txt

echo "=========================================="
echo "Agent Engine 削除"
echo "=========================================="
echo "Resource Name: ${AGENT_RESOURCE_NAME}"
echo ""

read -p "本当に削除しますか？ (y/N): " confirm
if [ "$confirm" != "y" ]; then
    echo "キャンセルしました"
    exit 0
fi

python3 -c "
import vertexai
from vertexai import agent_engines

vertexai.init(project='${PROJECT_ID}', location='${REGION}')
agent_engines.delete('${AGENT_RESOURCE_NAME}')
print('削除完了')
"

rm -f deploy/endpoint_info.txt
echo "endpoint_info.txt を削除しました"
