#!/usr/bin/env bash
# Alexandria 一键启动（默认只起 TTS + 穿透；LLM 可选，需 --llm）
# 用法：
#   bash start.sh          # 默认：只起 Alexandria TTS(4200) + 穿透
#   bash start.sh --llm   # 额外起 vLLM LLM server(11434)（拆书用，需时再开）
#   bash start.sh --stop-llm  # 停掉 vLLM
ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/app"
LOG="$ROOT/logs"; mkdir -p "$LOG"
WITH_LLM=0
for a in "$@"; do [ "$a" = "--llm" ] && WITH_LLM=1; [ "$a" = "--stop-llm" ] && pkill -f "vllm.entrypoints" && echo "已停 vLLM" && exit 0; done

echo "=== 清旧进程 ==="
[ "$WITH_LLM" = 1 ] || pkill -f "vllm.entrypoints" 2>/dev/null || true   # 默认清掉 LLM
pkill -f "app.py" 2>/dev/null || true
pkill -f "cloudflared tunnel" 2>/dev/null || true
sleep 2

echo "=== [1/2] 起 Alexandria web（venv-tts，@ 4200）==="
nohup "$ROOT/venv-tts/bin/python" "$APP/app.py" > "$LOG/alexandria.log" 2>&1 &
echo "  Alexandria PID $!，日志 $LOG/alexandria.log"

if [ "$WITH_LLM" = 1 ]; then
  echo "=== [2/3] 起 LLM vLLM server（venv-llm，Qwen2.5-7B-AWQ @ 11434/v1）==="
  nohup "$ROOT/venv-llm/bin/python" -m vllm.entrypoints.openai.api_server \
    --model Qwen/Qwen2.5-7B-Instruct-AWQ \
    --port 11434 --host 127.0.0.1 \
    --max-model-len 4096 --gpu-memory-utilization 0.85 \
    --quantization awq --served-model-name qwen2.5-7b-awq \
    --disable-log-requests > "$LOG/vllm.log" 2>&1 &
  echo "  vLLM PID $!，日志 $LOG/vllm.log（首次加载 ~2 分钟）"
else
  echo "=== 未起 LLM（默认）。要多角色拆书时：bash start.sh --llm ==="
fi

echo "=== 起穿透（4200 → trycloudflare）==="
if [ ! -x "$ROOT/cloudflared" ]; then
  curl -fsSL -o "$ROOT/cloudflared" https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64
  chmod +x "$ROOT/cloudflared"
fi
nohup "$ROOT/cloudflared" tunnel --no-autoupdate --url http://127.0.0.1:4200 > "$LOG/cloudflared.log" 2>&1 &

sleep 3
echo "=================================================="
echo "  Web/穿透 : grep trycloudflare $LOG/cloudflared.log"
echo "  Alexandria 日志 : tail -f $LOG/alexandria.log"
echo "  LLM(需 --llm)   : tail -f $LOG/vllm.log"
echo "=================================================="
