#!/usr/bin/env bash
# Alexandria 一键部署：两个隔离 venv（TTS 4.57.3 / LLM vLLM）+ 下模型
# 用法：在 Colab T4/L4 上 bash install.sh
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/app"
PY=python3

echo "=== [1/5] 建 venv-tts（qwen_tts + transformers 4.57.3）==="
"$PY" -m venv "$ROOT/venv-tts"
"$ROOT/venv-tts/bin/pip" install -q -U pip
# torch 先用系统/官方 cu130（T4 够）
"$ROOT/venv-tts/bin/pip" install -q -r "$ROOT/requirements-tts.txt"
echo "venv-tts 依赖 ok"

echo "=== [2/5] 建 venv-llm（vLLM 7B LLM server，独立 transformers）==="
"$PY" -m venv "$ROOT/venv-llm"
"$ROOT/venv-llm/bin/pip" install -q -U pip
"$ROOT/venv-llm/bin/pip" install -q -r "$ROOT/requirements-llm.txt"
echo "venv-llm 依赖 ok"

echo "=== [3/5] 下 Qwen3-TTS 模型（CustomVoice + Base，~8.5GB）==="
"$ROOT/venv-tts/bin/python" - <<'EOF'
from huggingface_hub import snapshot_download
for repo in ["Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice","Qwen/Qwen3-TTS-12Hz-1.7B-Base"]:
    p=snapshot_download(repo_id=repo)
    print(f"  OK {repo} -> {p}")
EOF

echo "=== [4/5] 下 vLLM 7B 量化 LLM（Qwen2.5-7B-Instruct-AWQ，~5GB）==="
"$ROOT/venv-llm/bin/python" - <<'EOF'
from huggingface_hub import snapshot_download
p=snapshot_download(repo_id="Qwen/Qwen2.5-7B-Instruct-AWQ")
print(f"  OK Qwen2.5-7B-Instruct-AWQ -> {p}")
EOF

echo "=== [5/5] 写 config.json（LLM 指向本地 vLLM 11434，TTS 本地）==="
cat > "$APP/config.json" <<EOF
{
  "llm": {
    "base_url": "http://127.0.0.1:11434/v1",
    "api_key": "local",
    "model_name": "qwen2.5-7b-awq"
  },
  "tts": {
    "mode": "local",
    "language": "chinese",
    "device": "auto",
    "parallel_workers": 2
  }
}
EOF
echo "✅ 部署完成。下一步：bash start.sh"
