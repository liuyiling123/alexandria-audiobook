#!/usr/bin/env bash
# Alexandria 一键启动：venv-llm(vLLM 11434) + venv-tts(Alexandria 4200) + 穿透
# 用法：bash start.sh   （Colab T4/L4，已跑过 install.sh）
ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/app"
LOG="$ROOT/logs"; mkdir -p "$LOG"

echo "=== 清旧进程 ==="
pkill -f "vllm.entrypoints" 2>/dev/null || true
pkill -f "app.py" 2>/dev/null || true
sleep 2

echo "=== [1/3] 起 LLM vLLM server（venv-llm，Qwen2.5-7B-AWQ @ 11434/v1）==="
nohup "$ROOT/venv-llm/bin/python" -m vllm.entrypoints.openai.api_server \
  --model Qwen/Qwen2.5-7B-Instruct-AWQ \
  --port 11434 --host 127.0.0.1 \
  --max-model-len 4096 --gpu-memory-utilization 0.85 \
  --quantization awq --served-model-name qwen2.5-7b-awq \
  --disable-log-requests \
  > "$LOG/vllm.log" 2>&1 &
echo "  vLLM PID $!，日志 $LOG/vllm.log（首次加载 ~2 分钟）"

echo "=== [2/3] 起 Alexandria web（venv-tts，@ 4200）==="
nohup "$ROOT/venv-tts/bin/python" "$APP/app.py" > "$LOG/alexandria.log" 2>&1 &
echo "  Alexandria PID $!，日志 $LOG/alexandria.log"

echo "=== [3/3] 起穿透（4200 → trycloudflare）==="
# 装 cloudflared
if [ ! -x "$ROOT/cloudflared" ]; then
  curl -fsSL -o "$ROOT/cloudflared" https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64
  chmod +x "$ROOT/cloudflared"
fi
pkill -f "cloudflared tunnel" 2>/dev/null || true
sleep 1
nohup "$ROOT/cloudflared" tunnel --no-autoupdate --url http://127.0.0.1:4200 \
  > "$LOG/cloudflared.log" 2>&1 &

sleep 3
echo "=================================================="
echo "日志目录: $LOG"
echo "  LLM    : tail -f $LOG/vllm.log        （看到 'Uvicorn running' 就绪）"
echo "  Web    : tail -f $LOG/alexandria.log   （看到 4200 在听）"
echo "  穿透   : grep trycloudflare $LOG/cloudflared.log"
echo "=================================================="
