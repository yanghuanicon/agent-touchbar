# Contributing to AgentTouchBar

Thank you for your interest in contributing to **AgentTouchBar**! Whether you want to report a bug, add support for a new AI coding agent, improve Touch Bar animations, or refine macOS compatibility, contributions are very welcome.

## Project Structure

```text
Sources/
  main.swift                # App entry point & lifecycle wiring
  Models.swift              # AgentKind, activity states, and status snapshot models
  DFRBridge.h / .m          # Private DFRFoundation Touch Bar bridge + libproc process scanner
  AgentDataMonitor.swift    # Lightweight mtime-cached polling & Codex/Claude/AGY telemetry readers
  PixelSprites.swift        # 14x14 pixel art definitions & pre-cached CGImage renderer
  TouchBarCardView.swift    # Split-stage Touch Bar card rendering & sprite animation state
  TouchBarManager.swift     # Control Strip icon, system modal Touch Bar, adaptive FPS scheduler
  MenuBarController.swift   # On-demand Menu Bar status item, actions, and LaunchAgent toggle
Scripts/
  install-hooks.py          # Non-destructive hook installer with automatic config backups
  uninstall-hooks.py        # Clean remover for hooks and LaunchAgent plist
  claude-hook.sh            # Claude Code lifecycle hook writer
  agy-hook.sh               # Antigravity lifecycle hook writer
Resources/
  AppIcon.icns              # Application bundle icon
build.sh                    # Universal (arm64 + x86_64) / native macOS app builder
```

## Local Development

### Prerequisites

- macOS 13+
- Xcode Command Line Tools (`xcode-select --install`)
- Python 3 (for hook scripts)

### Building & Testing Locally

```bash
# Fast single-architecture build for local iteration
bash build.sh --native

# Full Universal Binary (arm64 + x86_64) build
bash build.sh

# Launch the freshly built bundle
open build/AgentTouchBar.app
```

If your development Mac does not have a physical Touch Bar, the app automatically runs in **Menu Bar mode**, and you can enable **Demo Mode** from the Menu Bar or write `~/.agent-touchbar/override.json` to inspect state transitions.

### Script Checks

Before opening a pull request, please verify:

```bash
bash -n build.sh Scripts/*.sh
python3 -m py_compile Scripts/*.py
bash build.sh
```

## Pull Request Guidelines

1. Keep PRs focused on a single feature, fix, or refactor.
2. Preserve the zero-subprocess (`libproc`), zero-network, and low-memory design principles.
3. For any change touching `Scripts/install-hooks.py`, ensure `Scripts/uninstall-hooks.py` cleanly reverses it and always backs up existing user config files first.
4. Include clear reproduction steps or screenshots/recordings for visual Touch Bar changes.

## License

By contributing, you agree that your contributions will be licensed under the [MIT License](LICENSE).
