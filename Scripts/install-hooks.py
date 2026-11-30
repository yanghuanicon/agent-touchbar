#!/usr/bin/env python3
"""无损备份并安装 AgentTouchBar 所需的本地采集钩子（Claude statusline/hooks + AGY hooks）。"""
import json
import os
import shutil
import time
from pathlib import Path

HOME = Path.home()
PROJECT_DIR = Path(__file__).resolve().parent.parent
CLAUDE_HOOK_SCRIPT = str(PROJECT_DIR / "Scripts" / "claude-hook.sh")
AGY_HOOK_SCRIPT = str(PROJECT_DIR / "Scripts" / "agy-hook.sh")
MARKER = "# agent-touchbar-cache"


def backup_file(path: Path):
    if path.exists():
        ts = time.strftime("%Y%m%d-%H%M%S")
        bak = path.with_name(f"{path.name}.bak-agent-touchbar-{ts}")
        shutil.copy2(path, bak)
        print(f"已备份: {bak}")


def patch_claude_statusline():
    sl_path = HOME / ".claude" / "statusline-command.sh"
    if not sl_path.exists():
        print(f"跳过: 未找到 {sl_path}")
        return
    content = sl_path.read_text(encoding="utf-8")
    if MARKER in content:
        print("Claude statusline 缓存已接入，跳过重复写入")
        return

    backup_file(sl_path)
    snippet = (
        f'\n{MARKER}-start\n'
        'mkdir -p "$HOME/.agent-touchbar" 2>/dev/null || true\n'
        'printf \'%s\' "$input" > "$HOME/.agent-touchbar/claude-quota.json.tmp.$$" 2>/dev/null && '
        'mv "$HOME/.agent-touchbar/claude-quota.json.tmp.$$" "$HOME/.agent-touchbar/claude-quota.json" 2>/dev/null || true\n'
        f'{MARKER}-end\n'
    )
    if "input=$(cat)" in content:
        new_content = content.replace("input=$(cat)", "input=$(cat)" + snippet, 1)
    else:
        new_content = content + snippet

    sl_path.write_text(new_content, encoding="utf-8")
    print(f"已接入 Claude statusline 额度缓存: {sl_path}")


def patch_claude_hooks():
    settings_path = HOME / ".claude" / "settings.json"
    if not settings_path.exists():
        print(f"跳过: 未找到 {settings_path}")
        return

    data = json.loads(settings_path.read_text(encoding="utf-8"))
    hooks = data.setdefault("hooks", {})
    events = [
        "SessionStart",
        "UserPromptSubmit",
        "PreToolUse",
        "PostToolUse",
        "PermissionRequest",
        "Elicitation",
        "ElicitationResult",
        "Stop",
        "StopFailure",
        "SessionEnd",
    ]

    changed = False
    for ev in events:
        cmd = f"'{CLAUDE_HOOK_SCRIPT}' {ev}"
        entries = hooks.setdefault(ev, [])
        already = any(
            CLAUDE_HOOK_SCRIPT in h.get("command", "")
            for entry in entries
            if isinstance(entry, dict)
            for h in entry.get("hooks", [])
            if isinstance(h, dict)
        )
        if not already:
            entries.append({
                "hooks": [
                    {
                        "type": "command",
                        "command": cmd,
                        "timeout": 5,
                    }
                ]
            })
            changed = True

    if changed:
        backup_file(settings_path)
        tmp = settings_path.with_suffix(".json.tmp")
        tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        os.replace(tmp, settings_path)
        print(f"已接入 Claude 状态钩子: {settings_path}")
    else:
        print("Claude 状态钩子已存在，跳过")


def patch_agy_hooks():
    hooks_path = HOME / ".gemini" / "config" / "hooks.json"
    hooks_path.parent.mkdir(parents=True, exist_ok=True)
    if hooks_path.exists():
        data = json.loads(hooks_path.read_text(encoding="utf-8"))
    else:
        data = {}

    desired = {
        "SessionStart": [{"type": "command", "command": f"'{AGY_HOOK_SCRIPT}' SessionStart", "timeout": 5}],
        "PreInvocation": [{"type": "command", "command": f"'{AGY_HOOK_SCRIPT}' PreInvocation", "timeout": 5}],
        "PostToolUse": [{
            "matcher": "*",
            "hooks": [{"type": "command", "command": f"'{AGY_HOOK_SCRIPT}' PostToolUse", "timeout": 5}],
        }],
        "PostInvocation": [{"type": "command", "command": f"'{AGY_HOOK_SCRIPT}' PostInvocation", "timeout": 5}],
        "Stop": [{"type": "command", "command": f"'{AGY_HOOK_SCRIPT}' Stop", "timeout": 5}],
    }

    if data.get("agent-touchbar") == desired:
        print("AGY 状态钩子已存在，跳过")
        return

    if hooks_path.exists():
        backup_file(hooks_path)

    data["agent-touchbar"] = desired
    tmp = hooks_path.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    os.replace(tmp, hooks_path)
    print(f"已接入 AGY 状态钩子: {hooks_path}")


def patch_agy_statusline():
    sl_path = HOME / "antigravity" / "statusline.py"
    if not sl_path.exists():
        print(f"跳过: 未找到 {sl_path}")
        return
    content = sl_path.read_text(encoding="utf-8")
    if MARKER in content:
        print("AGY statusline 缓存已接入，跳过重复写入")
        return

    backup_file(sl_path)
    snippet = (
        f"    {MARKER}-start\n"
        "    try:\n"
        "        import os as _atb_os\n"
        "        _atb_dir = _atb_os.path.expanduser('~/.agent-touchbar')\n"
        "        _atb_os.makedirs(_atb_dir, exist_ok=True)\n"
        "        _atb_tmp = _atb_os.path.join(_atb_dir, f'agy-quota.json.tmp.{_atb_os.getpid()}')\n"
        "        with open(_atb_tmp, 'w', encoding='utf-8') as _atb_f:\n"
        "            _atb_f.write(raw)\n"
        "        _atb_os.replace(_atb_tmp, _atb_os.path.join(_atb_dir, 'agy-quota.json'))\n"
        "    except Exception:\n"
        "        pass\n"
        f"    {MARKER}-end\n"
    )
    anchor = "    parts = []\n"
    if anchor in content:
        new_content = content.replace(anchor, snippet + anchor, 1)
    else:
        print("跳过: 未在 statusline.py 找到预期注入点")
        return

    sl_path.write_text(new_content, encoding="utf-8")
    print(f"已接入 AGY statusline 额度缓存: {sl_path}")


if __name__ == "__main__":
    (HOME / ".agent-touchbar").mkdir(parents=True, exist_ok=True)
    patch_claude_statusline()
    patch_claude_hooks()
    patch_agy_statusline()
    patch_agy_hooks()
    print("所有钩子安装完成。")
