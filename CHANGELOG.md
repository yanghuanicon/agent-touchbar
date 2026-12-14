# Changelog

All notable changes to **AgentTouchBar** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-14

### Added
- Native macOS Touch Bar & Menu Bar companion for **OpenAI Codex**, **Claude Code**, and **Antigravity (`agy`)** written in pure Swift + Objective-C (~23 MB RAM).
- Handcrafted 14×14 pixel sprites with idle, working, waiting, and celebratory jump animations.
- Zero-subprocess `libproc` process detection (including Claude Code 2.x versioned native binaries) and `mtime`-cached local telemetry reading.
- Out-of-the-box OpenAI Codex session & `rate_limits` reader from `~/.codex/sessions/*.jsonl`.
- Non-destructive `install-hooks.py` and `uninstall-hooks.py` scripts for Claude Code and Antigravity status/quota integration.
- Adaptive Touch Bar animation scheduler (10 FPS working / 1 FPS idle / 0 FPS dismissed or screen asleep) and graceful Menu Bar-only fallback on non-Touch Bar Macs.
- Universal Binary (`arm64` + `x86_64`) build support in `build.sh`, bundled hook scripts inside `AgentTouchBar.app`, and GitHub Actions CI/Release workflows.
- Bilingual English & Simplified Chinese documentation and real-hardware Touch Bar demo media.
