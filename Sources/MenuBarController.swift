import AppKit
import Foundation

/// 顶部菜单栏（Menu Bar）控制中心：按需构建菜单项（仅在点击打开时刷新），零闲置开销
final class MenuBarController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let monitor: AgentDataMonitor
    private let touchBarManager: TouchBarManager
    private let menu = NSMenu()
    private var latestSnapshots: [AgentKind: AgentStatusSnapshot] = [:]

    private let launchAgentURL: URL = {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/com.agenttouchbar.app.plist")
    }()

    init(monitor: AgentDataMonitor, touchBarManager: TouchBarManager) {
        self.monitor = monitor
        self.touchBarManager = touchBarManager
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        if let button = statusItem.button {
            button.image = PixelSprites.makeTrayIcon(size: NSSize(width: 22, height: 16))
            button.toolTip = "AgentTouchBar — Claude / Antigravity / Codex 监控"
        }
        menu.delegate = self
        statusItem.menu = menu
    }

    func update(snapshots: [AgentKind: AgentStatusSnapshot]) {
        self.latestSnapshots = snapshots
    }

    func menuWillOpen(_ menu: NSMenu) {
        populateMenu(menu)
    }

    func focusApp(for kind: AgentKind) {
        let candidates: [String]
        switch kind {
        case .agy:
            candidates = ["Kero", "Antigravity", "iTerm2", "Warp", "Ghostty", "Terminal"]
        case .claude, .codex:
            candidates = ["Kero", "iTerm2", "Warp", "Ghostty", "Terminal", "Visual Studio Code"]
        }

        let running = NSWorkspace.shared.runningApplications
        for name in candidates {
            if let app = running.first(where: { $0.localizedName == name }) {
                app.activate()
                return
            }
        }
    }

    private func populateMenu(_ menu: NSMenu) {
        menu.removeAllItems()

        let header = NSMenuItem(title: "AgentTouchBar · 三智能体状态", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(NSMenuItem.separator())

        for kind in AgentKind.allCases {
            let snap = latestSnapshots[kind] ?? AgentStatusSnapshot.placeholder(for: kind)
            let dot = stateEmoji(snap.state)
            let mainTitle = "\(dot) \(kind.displayName)  [\(snap.state.shortLabel)]  \(snap.primaryQuotaText)"
            let mainItem = NSMenuItem(title: mainTitle, action: #selector(handleFocusAgent(_:)), keyEquivalent: "")
            mainItem.representedObject = kind.rawValue
            mainItem.target = self
            menu.addItem(mainItem)

            let subItem = NSMenuItem(title: "    \(snap.detailSubtitle)", action: nil, keyEquivalent: "")
            subItem.isEnabled = false
            menu.addItem(subItem)
        }

        menu.addItem(NSMenuItem.separator())

        let toggleBar = NSMenuItem(
            title: touchBarManager.isPresented ? "收起 Touch Bar 面板" : "展开 Touch Bar 面板",
            action: #selector(handleToggleTouchBar),
            keyEquivalent: "t"
        )
        toggleBar.target = self
        menu.addItem(toggleBar)

        let refresh = NSMenuItem(title: "立即刷新状态与额度", action: #selector(handleRefresh), keyEquivalent: "r")
        refresh.target = self
        menu.addItem(refresh)

        let demo = NSMenuItem(title: "演示模式（预览三小人全部动画）", action: #selector(handleToggleDemo), keyEquivalent: "d")
        demo.target = self
        demo.state = monitor.demoMode ? .on : .off
        menu.addItem(demo)

        let overrideURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".agent-touchbar/override.json")
        if FileManager.default.fileExists(atPath: overrideURL.path) {
            let clearOverride = NSMenuItem(title: "恢复真实数据（清除录制覆盖）", action: #selector(handleClearOverride), keyEquivalent: "")
            clearOverride.target = self
            menu.addItem(clearOverride)
        }

        let launchItem = NSMenuItem(title: "开机自动启动", action: #selector(handleToggleLaunchAtLogin), keyEquivalent: "")
        launchItem.target = self
        launchItem.state = FileManager.default.fileExists(atPath: launchAgentURL.path) ? .on : .off
        menu.addItem(launchItem)

        menu.addItem(NSMenuItem.separator())

        let quit = NSMenuItem(title: "退出 AgentTouchBar", action: #selector(handleQuit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
    }

    private func stateEmoji(_ state: AgentActivityState) -> String {
        switch state {
        case .working: return "🟢"
        case .waiting: return "🟡"
        case .idle: return "⚪️"
        case .offline: return "⚫️"
        }
    }

    @objc private func handleFocusAgent(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let kind = AgentKind(rawValue: raw) {
            focusApp(for: kind)
        }
    }

    @objc private func handleToggleTouchBar() {
        touchBarManager.toggleTouchBar()
    }

    @objc private func handleRefresh() {
        monitor.refreshNow()
    }

    @objc private func handleToggleDemo() {
        monitor.demoMode.toggle()
    }

    @objc private func handleClearOverride() {
        let overrideURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".agent-touchbar/override.json")
        try? FileManager.default.removeItem(at: overrideURL)
        monitor.refreshNow()
    }

    @objc private func handleToggleLaunchAtLogin() {
        let fm = FileManager.default
        if fm.fileExists(atPath: launchAgentURL.path) {
            try? fm.removeItem(at: launchAgentURL)
        } else {
            let appPath = Bundle.main.bundlePath
            let plist: [String: Any] = [
                "Label": "com.agenttouchbar.app",
                "ProgramArguments": ["/usr/bin/open", "-a", appPath],
                "RunAtLoad": true,
            ]
            try? fm.createDirectory(at: launchAgentURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            if let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
                try? data.write(to: launchAgentURL)
            }
        }
    }

    @objc private func handleQuit() {
        touchBarManager.teardown()
        NSApp.terminate(nil)
    }
}
