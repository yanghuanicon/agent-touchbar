# Security Policy

## Supported Versions

Only the latest release of **AgentTouchBar** receives security fixes and compatibility updates.

| Version | Supported |
| --- | --- |
| 1.x (latest) | Yes |

## Security & Privacy Model

AgentTouchBar is designed to run **100% locally** with minimal privileges:

- **Zero network access**: The app never makes outbound HTTP requests, collects telemetry, or sends session data anywhere.
- **Zero browser cookie scraping**: It reads only local CLI session files (`~/.codex/sessions/*.jsonl`) and local files written by official `statusLine` / hook scripts (`~/.agent-touchbar/`).
- **No subprocess execution in the monitor loop**: Process detection uses macOS `libproc` APIs in-process.
- **Reversible hook installation**: `Scripts/install-hooks.py` always creates timestamped backups before modifying local CLI config files, and `Scripts/uninstall-hooks.py` removes all injected snippets cleanly.

## Reporting a Vulnerability

If you discover a security vulnerability (for example, shell injection in hook scripts, unsafe file handling, or privilege escalation):

1. **Please do not open a public GitHub issue** with exploit details.
2. Use [GitHub Private Vulnerability Reporting](https://github.com/yanghuanicon/agent-touchbar/security/advisories/new) on this repository to submit a report directly to the maintainer.
3. Include a clear description of the issue, affected files/versions, and steps to reproduce.

You can expect an initial acknowledgement within **72 hours** and coordinated disclosure once a fix is released.
