#!/bin/bash
# Antigravity (AGY) 非拦截型状态钩子（不挂 PreToolUse，绝不拦截工具调用）
# 支持事件: SessionStart / PreInvocation / PostToolUse / PostInvocation / Stop
set -u

EVENT="${1:-unknown}"
STATE_DIR="$HOME/.agent-touchbar"
mkdir -p "$STATE_DIR"

INPUT=$(cat 2>/dev/null || true)

/usr/bin/python3 - "$EVENT" "$STATE_DIR/agy-state.json" <<'PY' "$INPUT" 2>/dev/null || true
import json, os, sys, time

event = sys.argv[1]
out_path = sys.argv[2]
raw = sys.argv[3] if len(sys.argv) > 3 else ""

payload = {}
if raw.strip():
    try:
        payload = json.loads(raw)
    except Exception:
        pass

state_map = {
    "SessionStart": "idle",
    "PreInvocation": "working",
    "PostToolUse": "working",
    "PostInvocation": "working",
    "Stop": "idle",
}

state = state_map.get(event, "idle")
tool_call = payload.get("toolCall") if isinstance(payload.get("toolCall"), dict) else {}
tool_name = tool_call.get("name") or payload.get("tool_name") or ""
model_name = payload.get("modelName") or ""
conv_id = payload.get("conversationId") or os.environ.get("ANTIGRAVITY_CONVERSATION_ID", "")

data = {
    "state": state,
    "event": event,
    "tool": tool_name,
    "model": model_name,
    "conversation_id": conv_id,
    "updated_at": time.time(),
}

tmp_path = out_path + ".tmp." + str(os.getpid())
with open(tmp_path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False)
os.replace(tmp_path, out_path)
PY

printf '{}\n'
