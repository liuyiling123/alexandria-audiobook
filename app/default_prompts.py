import os

# 优先用中文版提示词（default_prompts_zh.txt），不存在则回退英文版
_ZH_FILE = os.path.join(os.path.dirname(__file__), "..", "default_prompts_zh.txt")
_EN_FILE = os.path.join(os.path.dirname(__file__), "..", "default_prompts.txt")
_PROMPTS_FILE = _ZH_FILE if os.path.exists(_ZH_FILE) else _EN_FILE


_prompt_cache = {"mtime": None, "prompts": None}


def load_default_prompts():
    """Read default_prompts.txt from disk and return (system_prompt, user_prompt).

    Uses an mtime-based cache to pick up edits without restarting the app,
    avoiding redundant disk reads when the file hasn't changed.
    """
    try:
        mtime = os.path.getmtime(_PROMPTS_FILE)
    except FileNotFoundError:
        raise RuntimeError(
            f"prompt file not found at {os.path.abspath(_PROMPTS_FILE)}. "
            "This file is required for LLM prompt defaults."
        )

    if _prompt_cache["mtime"] == mtime and _prompt_cache["prompts"] is not None:
        return _prompt_cache["prompts"]

    try:
        with open(_PROMPTS_FILE, "r", encoding="utf-8") as f:
            raw = f.read()
    except Exception as e:
        raise RuntimeError(f"Error reading {os.path.basename(_PROMPTS_FILE)}: {e}")

    parts = raw.split("---SEPARATOR---", maxsplit=1)
    if len(parts) != 2:
        raise RuntimeError(
            f"{os.path.basename(_PROMPTS_FILE)} is malformed: expected exactly one '---SEPARATOR---' delimiter."
        )

    prompts = (parts[0].strip(), parts[1].strip())
    _prompt_cache["mtime"] = mtime
    _prompt_cache["prompts"] = prompts
    return prompts


# Cached at import time — used by generate_script.py (subprocess, fresh each run)
DEFAULT_SYSTEM_PROMPT, DEFAULT_USER_PROMPT = load_default_prompts()
