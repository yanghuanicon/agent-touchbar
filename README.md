# AgentTouchBar

<p align="center">
  <strong>Native macOS Touch Bar &amp; Menu Bar pixel companion for OpenAI Codex, Claude Code, and Antigravity.</strong>
</p>

<p align="center">
  <a href="https://github.com/yanghuanicon/agent-touchbar/actions/workflows/ci.yml"><img src="https://github.com/yanghuanicon/agent-touchbar/actions/workflows/ci.yml/badge.svg" alt="Build Status" /></a>
  <a href="https://github.com/yanghuanicon/agent-touchbar/releases/latest"><img src="https://img.shields.io/github/v/release/yanghuanicon/agent-touchbar?color=2ea043" alt="Latest Release" /></a>
  <img src="https://img.shields.io/badge/macOS-13%2B%20(Universal)-000000?logo=apple" alt="macOS 13+ Universal" />
  <img src="https://img.shields.io/badge/Swift%20%2B%20Obj--C-~23%20MB%20RAM-F05138?logo=swift&logoColor=white" alt="Native Swift ~23 MB RAM" />
  <a href="LICENSE"><img src="https://img.shields.io/github/license/yanghuanicon/agent-touchbar" alt="MIT License" /></a>
</p>

<p align="center">
  English | <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <img src="assets/demo.gif" width="420" alt="AgentTouchBar live demo on a MacBook Pro Touch Bar" />
  <br />
  <sub>Real hardware demo (<a href="assets/demo.mp4">watch 1080p video with audio</a>)</sub>
</p>

---

**AgentTouchBar** brings your AI coding agents onto the physical MacBook Pro **Touch Bar** and **Menu Bar** with handcrafted 14×14 animated pixel sprites, live activity states (`working` / `waiting` / `idle` / `offline`), and real-time remaining rate-limit quotas — built in pure **Swift + Objective-C** with **zero Electron**, **zero extra API tokens**, and **zero browser cookie scraping**.

> Don't have a Touch Bar Mac? AgentTouchBar automatically falls back to a lightweight **Menu Bar** monitor so you can still track Codex, Claude Code, and Antigravity at a glance.

## Features

- **Three Handcrafted 14×14 Pixel Companions**
  - **OpenAI Codex**: Emerald-green `>_` terminal bot with a blinking console cursor and alternating walk cycle.
  - **Claude Code**: Warm-orange Clawd crab that naps with floating `z`s when idle, walks briskly while working, and raises a `!` alert when waiting for confirmation.
  - **Antigravity (`agy`)**: Indigo space cat with a scanning cyan visor, gentle tail wag, and occasional blink.
- **Clean Split-Stage Touch Bar Cards (Zero Overlap)**
  - **Left stage**: Dedicated dark habitat where each sprite paces smoothly while working and returns to center when idle.
  - **Right telemetry panel**: Agent name, breathing status dot, color-coded remaining quota bar (amber `< 45%`, red `< 20%`), and remaining percentage.
- **Real-Time Status & Quotas — Zero Extra Tokens, Zero Risky Cookies**
  - **OpenAI Codex** *(works out of the box)*: Scans `~/.codex/sessions/*.jsonl` using directory throttling and `mtime` caching to read the latest `rate_limits` and activity state.
  - **Claude Code**: Integrates cleanly with official `statusLine` and lifecycle hooks to reflect `5h` / `7d` remaining quotas, reset times, and active tool state.
  - **Antigravity**: Integrates with official `statusLine` and non-blocking hooks (`SessionStart`, `PreInvocation`, `PostToolUse`, `PostInvocation`, `Stop`).
- **Native & Ultra-Lightweight**
  - Pure Swift + Objective-C universal binary (`arm64` + `x86_64`), **~23 MB** memory footprint.
  - In-process `libproc` process detection (**0 spawned subprocesses**), pre-cached `CGImage` sprite frames, dirty-checked redraws, and adaptive frame rates (**10 FPS** working / **1 FPS** idle / **0 FPS** when dismissed or screen asleep).

## How Data Collection Works

| Agent | Process Detection | Live State | Remaining Quota | Extra Setup |
| --- | --- | --- | --- | --- |
| **OpenAI Codex** | `libproc` (`codex` / `bin/codex`) | Latest session `mtime` | Local `~/.codex/sessions/*.jsonl` `rate_limits` | None (works out of the box) |
| **Claude Code** | `libproc` (`claude` & 2.x versioned binary) | Lifecycle hooks + project `mtime` fallback | Official `statusLine` cache (`5h` / `7d`) | Optional `install-hooks.py` |
| **Antigravity** | `libproc` (`agy` / `Antigravity`) | Non-blocking hooks + brain/session `mtime` | Official `statusLine` cache (`5h` / `7d`) | Optional `install-hooks.py` |

## Requirements

- **macOS 13 (Ventura) or later** (Universal Binary: supports both Intel & Apple Silicon M1/M2 MacBook Pros with Touch Bar, plus Menu Bar-only mode on any Mac)
- If building from source: Xcode Command Line Tools (`xcode-select --install`)

## Installation

### Option 1: Download Prebuilt App (Recommended)

1. Download the latest `AgentTouchBar-v*-macos-universal.zip` from [GitHub Releases](https://github.com/yanghuanicon/agent-touchbar/releases/latest).
2. Unzip and move `AgentTouchBar.app` into `/Applications`.
3. Because the app is ad-hoc signed (not Apple-notarized), clear the quarantine attribute on first launch:
   ```bash
   xattr -dr com.apple.quarantine /Applications/AgentTouchBar.app
   open /Applications/AgentTouchBar.app
   ```
4. *(Optional, for Claude Code & Antigravity hooks — Codex needs no setup)* Run the bundled hook installer (automatically backs up existing config files before editing):
   ```bash
   python3 /Applications/AgentTouchBar.app/Contents/Resources/Scripts/install-hooks.py
   ```

### Option 2: Build from Source

```bash
git clone https://github.com/yanghuanicon/agent-touchbar.git
cd agent-touchbar

# 1. Build a Universal Binary (arm64 + x86_64) into build/AgentTouchBar.app
#    Pass --native for a faster single-architecture local build
bash build.sh

# 2. Install into /Applications
cp -R build/AgentTouchBar.app /Applications/AgentTouchBar.app

# 3. (Optional) Install lossless local hooks for Claude Code & Antigravity
python3 Scripts/install-hooks.py

# 4. Launch
open /Applications/AgentTouchBar.app
```

## Usage & Controls

- **Collapse / Expand Touch Bar**: Tap `✕` on the left of the Touch Bar to switch back to the system strip; tap the colorful 3-sprite icon in the Control Strip on the right to bring AgentTouchBar back anytime.
- **Tap Any Agent Card**: The sprite performs a celebratory jump and focuses your terminal or IDE window (supports Kero, Antigravity, iTerm2, Warp, Ghostty, Terminal, and VS Code).
- **Menu Bar Control Center**:
  - View full `5h` / `7d` remaining quotas, active model/tool, and exact reset times
  - Toggle **Demo Mode** to preview all pixel animations
  - Toggle **Launch at Login**
  - Manually refresh or dismiss/present the Touch Bar
- **Clean Uninstall (Hooks & LaunchAgent)**:
  ```bash
  python3 Scripts/uninstall-hooks.py
  ```

## Demo / Recording Override Mode (Optional)

To showcase specific states or quota levels without modifying real agent data, create `~/.agent-touchbar/override.json`:

```json
{
  "claude": { "state": "working", "primaryRemainingPercent": 20, "primaryQuotaText": "5h 20%" },
  "agy": { "state": "working" },
  "codex": { "state": "idle", "primaryRemainingPercent": 5, "primaryQuotaText": "5h 5%" }
}
```

Delete the file or click **Restore Real Data** in the Menu Bar to resume live monitoring within 2 seconds.

## Privacy & Security

- **100% local execution**: Zero network requests, zero analytics, zero telemetry.
- **Zero extra API cost**: Never calls OpenAI, Anthropic, or Google endpoints on your behalf.
- **Zero browser cookie extraction**: Reads only local CLI session files and official local hook/statusLine outputs.
- **Reversible hook setup**: `Scripts/install-hooks.py` creates timestamped backups before touching any config file, and `Scripts/uninstall-hooks.py` cleanly removes all injected snippets and LaunchAgents.

## Contributing

Bug reports, ideas (such as supporting additional coding agents or customizing terminal focus targets), and pull requests are welcome! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for local build instructions and code structure.

## License

[MIT](LICENSE)
