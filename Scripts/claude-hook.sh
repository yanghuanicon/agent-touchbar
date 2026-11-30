#!/bin/bash
# Claude Code 状态钩子：从 stdin 读取事件 JSON，原子写入 ~/.agent-touchbar/claude-state.json
# 参数 $1: 事件名称（SessionStart / UserPromptSubmit / PreToolUse / PostToolUse / PermissionRequest / Stop / SessionEnd）
set -u

EVENT="${1:-unknown}"
STATE_DIR="$HOME/.agent-touchbar"
mkdir -p "$STATE_DIR"

INPUT=$(cat 2>/dev/null || true)

/usr/bin/python3 - "$EVENT" "$STATE_DIR/claude-state.json" <<'PY' "$INPUT" 2>/dev/null || true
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
    "UserPromptSubmit": "working",
    "PreToolUse": "working",
    "PostToolUse": "working",
    "SubagentStart": "working",
    "SubagentStop": "working",
    "PermissionRequest": "waiting",
    "Elicitation": "waiting",
    "ElicitationResult": "working",
    "Stop": "idle",
    "StopFailure": "idle",
    "SessionEnd": "idle",
}

state = state_map.get(event, "idle")
tool_name = payload.get("tool_name") or payload.get("toolName") or ""
session_id = payload.get("session_id") or payload.get("sessionId") or ""
cwd = payload.get("cwd") or ""

data = {
    "state": state,
    "event": event,
    "tool": tool_name,
    "session_id": session_id,
    "cwd": cwd,
    "updated_at": time.time(),
}

tmp_path = out_path + ".tmp." + str(os.getpid())
with open(tmp_path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False)
os.replace(tmp_path, out_path)
PY

printf '{}\n'
