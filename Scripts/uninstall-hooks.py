#!/usr/bin/env python3
"""无损移除 AgentTouchBar 写入的钩子与开机自启配置。"""
import json
import os
import re
from pathlib import Path

HOME = Path.home()
PROJECT_DIR = Path(__file__).resolve().parent.parent
CLAUDE_HOOK_SCRIPT = str(PROJECT_DIR / "Scripts" / "claude-hook.sh")
MARKER = "# agent-touchbar-cache"


def unpatch_claude_statusline():
    sl_path = HOME / ".claude" / "statusline-command.sh"
    if not sl_path.exists():
        return
    content = sl_path.read_text(encoding="utf-8")
    cleaned = re.sub(
        rf"\n?{re.escape(MARKER)}-start[\s\S]*?{re.escape(MARKER)}-end\n?",
        "",
        content,
    )
    if cleaned != content:
        sl_path.write_text(cleaned, encoding="utf-8")
        print(f"已移除 Claude statusline 缓存片段: {sl_path}")


def unpatch_claude_hooks():
    settings_path = HOME / ".claude" / "settings.json"
    if not settings_path.exists():
        return
    data = json.loads(settings_path.read_text(encoding="utf-8"))
    hooks = data.get("hooks", {})
    changed = False
    for ev, entries in list(hooks.items()):
        if not isinstance(entries, list):
            continue
        new_entries = []
        for entry in entries:
            if isinstance(entry, dict) and any(
                CLAUDE_HOOK_SCRIPT in h.get("command", "")
                for h in entry.get("hooks", [])
                if isinstance(h, dict)
            ):
                changed = True
                continue
            new_entries.append(entry)
        hooks[ev] = new_entries

    if changed:
        tmp = settings_path.with_suffix(".json.tmp")
        tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        os.replace(tmp, settings_path)
        print(f"已移除 Claude 状态钩子: {settings_path}")


def unpatch_agy_hooks():
    hooks_path = HOME / ".gemini" / "config" / "hooks.json"
    if not hooks_path.exists():
        return
    data = json.loads(hooks_path.read_text(encoding="utf-8"))
    if "agent-touchbar" in data:
        del data["agent-touchbar"]
        tmp = hooks_path.with_suffix(".json.tmp")
        tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        os.replace(tmp, hooks_path)
        print(f"已移除 AGY 状态钩子: {hooks_path}")


def remove_launch_agent():
    plist = HOME / "Library" / "LaunchAgents" / "com.agenttouchbar.app.plist"
    if plist.exists():
        plist.unlink()
        print(f"已移除开机自启配置: {plist}")


def unpatch_agy_statusline():
    sl_path = HOME / "antigravity" / "statusline.py"
    if not sl_path.exists():
        return
    content = sl_path.read_text(encoding="utf-8")
    cleaned = re.sub(
        rf"[ \t]*{re.escape(MARKER)}-start[\s\S]*?{re.escape(MARKER)}-end\n?",
        "",
        content,
    )
    if cleaned != content:
        sl_path.write_text(cleaned, encoding="utf-8")
        print(f"已移除 AGY statusline 缓存片段: {sl_path}")


if __name__ == "__main__":
    unpatch_claude_statusline()
    unpatch_claude_hooks()
    unpatch_agy_statusline()
    unpatch_agy_hooks()
    remove_launch_agent()
    print("卸载清理完成。")
