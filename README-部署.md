# Alexandria Audiobook — 一键部署（Colab GPU）

两个隔离 venv，互不影响：
- `venv-tts`：qwen_tts + transformers **4.57.3**（TTS 引擎 + FastAPI web @4200）
- `venv-llm`：vLLM + transformers 5.x（7B LLM 拆书 server @11434/v1）

## 在 Colab 部署（T4/L4，选 GPU 运行时）
```bash
# 1) 克隆你的仓库
git clone https://github.com/liuyiling123/alexandria-audiobook
cd alexandria-audiobook

# 2) 一键安装（建两 venv + 装依赖 + 下 Qwen3-TTS 8.5G + vLLM 7B 5G + 写 config.json）
bash install.sh

# 3) 一键启动（默认只起 TTS + 穿透；LLM 需 --llm 才起）
bash start.sh            # 默认：Alexandria 4200 + 穿透（不开 LLM）
bash start.sh --llm     # 要多角色拆书时，额外起 vLLM 11434
```

> **默认不起 LLM**（省显存/资源）。想多角色拆书时 `bash start.sh --llm`；
> 只想要单人文有声书，直接用界面「单人文模式」开关（跳过 LLM）。

## 验证
```bash
tail -f logs/vllm.log          # 看到 "Uvicorn running ... 11434" = LLM 就绪
tail -f logs/alexandria.log    # 看到 4200 在听 = Web 就绪
grep trycloudflare logs/cloudflared.log   # 公网入口
```

## 公网
`start.sh` 会起 trycloudflare 穿透 4200，拿到 `https://xxx.trycloudflare.com` 直接用。
（临时、无密码；正式用 Named Tunnel + Access。）

## 关键说明
- **TTS 模型**：Qwen3-TTS-12Hz-1.7B（CustomVoice + Base），install.sh 自动下
- **LLM 拆书**：Qwen2.5-7B-Instruct-AWQ（vLLM），T4 16G 跑 7B 量化够
- **语言**：config.json 里 `tts.language = chinese`（小写，qwen_tts 要小写 key）
- **两个 venv 隔离**：vLLM 的 transformers 5.x 不会影响 qwen_tts 的 4.57.3

## 本机跑（非 Colab）
- `install.sh` 用系统 python；Colab 上没有 venv 权限时用 `--system-site-packages` 或 conda 环境
- 本机 Windows 用 conda 建两个环境代替 venv：
  ```
  conda create -n alex-tts python=3.12 && pip install -r requirements-tts.txt
  conda create -n alex-llm python=3.12 && pip install -r requirements-llm.txt
  ```

## 常见问题
| 现象 | 原因/解法 |
|---|---|
| `No module named qwen_tts` | requirements-tts 已含 `qwen-tts`；确认在 venv-tts 里跑 |
| `Unsupported languages: ['中文']` | config.json language 必须小写 `chinese`（已写死）；_norm_lang 已兜底 |
| `check_model_inputs missing 'func'` | transformers 版本乱（vLLM 升级污染）；两 venv 隔离后不会发生 |
| LLM 拆书卡住 | 看 logs/vllm.log，首次加载 7B 要 ~2 分钟；确认 "Uvicorn running" |
| T4 OOM | 7B + Qwen3-TTS 同时跑吃显存；生成有声书时先停 vLLM（pkill vllm），配完书再起 |
